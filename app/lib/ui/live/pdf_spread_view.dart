import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../widgets/centered_spinner.dart';
import 'pdf_crop.dart';

/// Position in a PDF shown as two pages side by side, or page by page
/// (ADR-0009).
///
/// Spreads are pages 1–2, 3–4, …; a last odd page is shown alone on the
/// left. Shown page by page, every page is a spread of its own. [next] and
/// [previous] turn a whole spread and return false at the end or start, so
/// live mode moves on to the next or previous song.
class PdfSpreadController extends ChangeNotifier {
  int _first = 1;
  int _pageCount = 0;

  /// Pages per spread: 2, or 1 when the pages are shown one by one.
  int _perSpread = 2;

  /// Number of spreads; 0 while no document is shown.
  int get spreadCount => (_pageCount + _perSpread - 1) ~/ _perSpread;

  /// The visible spread, 0-based.
  int get spread => (_first - 1) ~/ _perSpread;

  /// First (left) page number of the visible spread, 1-based.
  int get firstPage => _first;

  /// Number of pages; 0 while no document is shown.
  int get pageCount => _pageCount;

  bool get isReady => _pageCount > 0;

  /// Called while the spread is built; listeners (the page hint of live
  /// mode) are told about a new page count after the frame.
  void _attach(int pageCount, {int perSpread = 2}) {
    final changed = pageCount != _pageCount || perSpread != _perSpread;
    _pageCount = pageCount;
    _perSpread = perSpread;
    if (_first > pageCount) _first = pageCount;
    if (_first < 1) _first = 1;
    // The spread that holds the page shown before (the device was turned).
    _first -= (_first - 1) % perSpread;
    if (changed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notifyListeners();
      });
    }
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _detach() => _pageCount = 0;

  bool next() {
    if (!isReady || _first + _perSpread > _pageCount) return false;
    _first += _perSpread;
    notifyListeners();
    return true;
  }

  bool previous() {
    if (!isReady || _first <= 1) return false;
    _first -= _perSpread;
    notifyListeners();
    return true;
  }
}

/// Shows two pages of a PDF side by side, or one page ([single]), fitted to
/// the available space. Taps are left to the live screen, which turns the
/// spreads.
class PdfSpreadView extends StatefulWidget {
  const PdfSpreadView({
    super.key,
    required this.documentRef,
    required this.controller,
    this.pageOverlay,
    this.single = false,
    this.crop = false,
    this.knownCrop,
    this.onCropFound,
  });

  /// One page at a time instead of two side by side (portrait).
  final bool single;

  /// Cuts off the white margin around the content ([pdfContentCrop], #1578):
  /// the content is fitted to the space instead of the whole page.
  final bool crop;

  /// The crop of this document as found before ([PdfCropStore]); null: its
  /// pages are looked at, the shown ones first (#2024).
  final Rect? knownCrop;

  /// The crop of the whole document was found, to be stored.
  final ValueChanged<Rect>? onCropFound;

  final PdfDocumentRef documentRef;
  final PdfSpreadController controller;

  /// Laid over each page, exactly on the page (e.g. freehand annotations,
  /// ADR-0032).
  final Widget Function(int pageNumber)? pageOverlay;

  @override
  State<PdfSpreadView> createState() => _PdfSpreadViewState();
}

class _PdfSpreadViewState extends State<PdfSpreadView> {
  /// The reference given to the document builder. A rebuild creates a new
  /// reference to the same file; the builder would drop the loaded document
  /// and its rendered pages for it, so the reference only changes with the
  /// document (its key).
  late PdfDocumentRef _documentRef = widget.documentRef;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(PdfSpreadView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.documentRef.key != _documentRef.key) {
      _documentRef = widget.documentRef;
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller
        ..removeListener(_changed)
        .._detach();
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller
      ..removeListener(_changed)
      .._detach();
    super.dispose();
  }

  void _changed() => setState(() {});

  /// What the crop [_crop] was chosen for: it stays while the spread is
  /// shown, so the pages do not change their size under the eyes when more
  /// pages of the document are read.
  (PdfDocument, int, bool)? _cropOf;
  Rect? _crop;
  PdfDocument? _scanned;

  /// The crop for the spread that starts at page [first]; null while its
  /// pages are looked at.
  Rect? _cropFor(PdfDocument document, int first) {
    final shown = (document, first, widget.single);
    if (_cropOf == shown) return _crop;
    _cropOf = shown;
    if (widget.knownCrop case final known? when _scanned != document) {
      return _crop = known;
    }
    final scan = PdfCropScan.of(document);
    if (_scanned != document) {
      _scanned = document;
      final found = widget.onCropFound;
      unawaited(
        scan.whole.then((crop) {
          if (!scan.failed) found?.call(crop);
        }),
      );
    }
    final pages = [
      first,
      if (!widget.single && first < document.pages.length) first + 1,
    ];
    if (scan.cropNow(pages) case final crop?) return _crop = crop;
    unawaited(
      scan.cropFor(pages).then((crop) {
        if (mounted && _cropOf == shown) setState(() => _crop = crop);
      }),
    );
    return _crop = null;
  }

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ColoredBox(
      color: background,
      child: PdfDocumentViewBuilder(
        documentRef: _documentRef,
        loadingBuilder: (context) => const CenteredSpinner(),
        builder: (context, document) {
          if (document == null) return const SizedBox.expand();
          final controller = widget.controller
            .._attach(document.pages.length, perSpread: widget.single ? 1 : 2);
          final first = controller.firstPage;
          Widget page(int number, Rect crop) {
            if (number > document.pages.length) return const SizedBox.shrink();
            final alignment = widget.single
                ? Alignment.center
                : number == first
                ? Alignment.centerRight
                : Alignment.centerLeft;
            final overlay = widget.pageOverlay;
            final pdfPage = document.pages[number - 1];
            // The page may reach out of its space with a crop: the stack
            // clips it.
            return LayoutBuilder(
              builder: (context, box) {
                final rect = croppedPageRect(
                  box.biggest,
                  pdfPage.width / pdfPage.height,
                  alignment,
                  crop,
                );
                return Stack(
                  children: [
                    Positioned.fromRect(
                      rect: rect,
                      child: PdfPageView(
                        key: ValueKey('pdf-spread-page-$number'),
                        document: document,
                        pageNumber: number,
                      ),
                    ),
                    if (overlay != null)
                      Positioned.fromRect(rect: rect, child: overlay(number)),
                  ],
                );
              },
            );
          }

          Widget spread(Rect crop) => Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: page(first, crop)),
                if (!widget.single) ...[
                  const SizedBox(width: 8),
                  Expanded(child: page(first + 1, crop)),
                ],
              ],
            ),
          );

          if (!widget.crop) return spread(wholePage);
          // The pages are shown once their own content is known; the rest
          // of the document is looked at meanwhile.
          final crop = _cropFor(document, first);
          return crop == null ? const CenteredSpinner() : spread(crop);
        },
      ),
    );
  }
}
