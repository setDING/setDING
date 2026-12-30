import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../settings/settings.dart' show sharedPreferencesProvider;

/// The whole page: nothing is cut off.
const wholePage = Rect.fromLTWH(0, 0, 1, 1);

/// Width in pixels a page is rendered at to look for its content: enough
/// for the small grey page number of a footer to count.
const _scanWidth = 400;

/// A pixel darker than this (0–255, on every colour channel at once) is
/// ink; the light grey of a scan is paper.
const _inkBelow = 216;

/// Kept around the content, as a share of the page.
const _padding = 0.015;

/// A crop that keeps more than this share of the width and of the height is
/// not worth it: the whole page is shown.
const _worthBelow = 0.97;

/// Where the content of a page image is, as shares (0…1) of its width and
/// height; null for an empty page.
///
/// [pixels] holds [width] × [height] pixels of four bytes, the alpha last
/// (BGRA or RGBA). A row or column counts only with a few ink pixels, so
/// the specks of a scan at the edge do not keep the margin.
Rect? inkBounds(Uint8List pixels, int width, int height) {
  if (width <= 0 || height <= 0 || pixels.length < width * height * 4) {
    return null;
  }
  final rows = Uint32List(height);
  final columns = Uint32List(width);
  var i = 0;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++, i += 4) {
      if (pixels[i] < _inkBelow ||
          pixels[i + 1] < _inkBelow ||
          pixels[i + 2] < _inkBelow) {
        rows[y]++;
        columns[x]++;
      }
    }
  }
  // Two pixels at this size are a thin line across half a percent of the
  // page: page numbers and single notes still count.
  (int, int)? range(Uint32List counts) {
    final first = counts.indexWhere((c) => c >= 2);
    if (first < 0) return null;
    return (first, counts.lastIndexWhere((c) => c >= 2) + 1);
  }

  final x = range(columns);
  final y = range(rows);
  if (x == null || y == null) return null;
  return Rect.fromLTRB(
    x.$1 / width,
    y.$1 / height,
    x.$2 / width,
    y.$2 / height,
  );
}

/// One crop for all pages of a document from the content of each page
/// ([inkBounds]; null for an empty page): their union with a little room
/// around it, so the size does not jump between pages. [wholePage] when
/// little or nothing would be cut off.
Rect documentCrop(Iterable<Rect?> pages) {
  Rect? union;
  for (final page in pages) {
    if (page == null) continue;
    union = union?.expandToInclude(page) ?? page;
  }
  if (union == null) return wholePage;
  final crop = union.inflate(_padding).intersect(wholePage);
  return crop.width > _worthBelow && crop.height > _worthBelow
      ? wholePage
      : crop;
}

final _scans = Expando<PdfCropScan>('pdf crop');

/// The part of the pages of [document] that holds their content, as shares
/// of the page ([documentCrop]), once all pages are looked at.
Future<Rect> pdfContentCrop(PdfDocument document) =>
    PdfCropScan.of(document).whole;

/// Looks for the content of the pages of a document (#1578): the pages are
/// rendered small, one after the other, the ones asked for first ([cropFor])
/// so that a long PDF is shown before all of them are read (#2024). Kept
/// with the document, so each page is read once.
class PdfCropScan {
  PdfCropScan._(this._document);

  /// The scan of [document]; it starts with the first question.
  static PdfCropScan of(PdfDocument document) =>
      _scans[document] ??= PdfCropScan._(document);

  final PdfDocument _document;

  /// The content of the pages read so far, by page number.
  final _bounds = <int, Rect?>{};
  final _waiting = <({List<int> pages, Completer<Rect> crop})>[];
  bool _failed = false;

  /// A page could not be rendered: the whole pages are shown.
  bool get failed => _failed;

  /// The crop of the whole document.
  late final Future<Rect> whole = _run();

  /// The crop from the pages read so far, or null while one of [pages] is
  /// not among them.
  Rect? cropNow(Iterable<int> pages) {
    if (_failed) return wholePage;
    if (!pages.every(_bounds.containsKey)) return null;
    return documentCrop(_bounds.values);
  }

  /// A crop that keeps the content of [pages], which are read next.
  Future<Rect> cropFor(Iterable<int> pages) {
    final list = [
      for (final p in pages)
        if (p >= 1 && p <= _document.pages.length) p,
    ];
    if (cropNow(list) case final crop?) return Future.value(crop);
    final waiter = (pages: list, crop: Completer<Rect>());
    _waiting.add(waiter);
    unawaited(whole);
    return waiter.crop.future;
  }

  void _answer() {
    _waiting.removeWhere((w) {
      final crop = cropNow(w.pages);
      if (crop != null) w.crop.complete(crop);
      return crop != null;
    });
  }

  int? _next() {
    for (final w in _waiting) {
      for (final p in w.pages) {
        if (!_bounds.containsKey(p)) return p;
      }
    }
    for (var p = 1; p <= _document.pages.length; p++) {
      if (!_bounds.containsKey(p)) return p;
    }
    return null;
  }

  Future<Rect> _run() async {
    // The question that starts the scan is known before the first page.
    await null;
    for (var number = _next(); number != null; number = _next()) {
      try {
        _bounds[number] = await _scanPage(_document.pages[number - 1]);
      } on Object {
        // E.g. the document was closed while its pages were read.
        _failed = true;
        _answer();
        return wholePage;
      }
      _answer();
    }
    return documentCrop(_bounds.values);
  }
}

Future<Rect?> _scanPage(PdfPage page) async {
  if (page.width <= 0 || page.height <= 0) throw StateError('no size');
  final height = math.max(1, (_scanWidth * page.height / page.width).round());
  final image = await page.render(
    fullWidth: _scanWidth.toDouble(),
    fullHeight: height.toDouble(),
  );
  if (image == null) throw StateError('not rendered');
  try {
    return inkBounds(image.pixels, image.width, image.height);
  } finally {
    image.dispose();
  }
}

/// The crops found on this device, so the pages of a PDF are read only once
/// (#2024): per attachment with the size of its file, as another file has
/// another content. A cache in the preferences, neither synced nor part of a
/// backup; the oldest crops leave it first.
class PdfCropStore {
  PdfCropStore(this._prefs);

  final SharedPreferences _prefs;

  /// Raised when the detection changes, so all crops are found again.
  static const key = 'pdfCrops.1';
  static const maxEntries = 500;

  Map<String, dynamic> _read() {
    try {
      final stored = _prefs.getString(key);
      return stored == null ? {} : jsonDecode(stored) as Map<String, dynamic>;
    } on Object {
      return {};
    }
  }

  static String _entry(String attachmentId, int sizeBytes) =>
      '$attachmentId/$sizeBytes';

  /// The crop of the file of [attachmentId] with [sizeBytes], or null when
  /// it is not known yet.
  Rect? lookup(String attachmentId, int sizeBytes) {
    if (_read()[_entry(attachmentId, sizeBytes)]
        case [final num l, final num t, final num r, final num b]
        when l < r && t < b) {
      return Rect.fromLTRB(
        l.toDouble(),
        t.toDouble(),
        r.toDouble(),
        b.toDouble(),
      ).intersect(wholePage);
    }
    return null;
  }

  Future<void> save(String attachmentId, int sizeBytes, Rect crop) async {
    final all = _read()..removeWhere((k, _) => k.startsWith('$attachmentId/'));
    while (all.length >= maxEntries) {
      all.remove(all.keys.first);
    }
    all[_entry(attachmentId, sizeBytes)] = [
      crop.left,
      crop.top,
      crop.right,
      crop.bottom,
    ];
    await _prefs.setString(key, jsonEncode(all));
  }
}

final pdfCropStoreProvider = Provider<PdfCropStore>(
  (ref) => PdfCropStore(ref.watch(sharedPreferencesProvider)),
);

/// Where a page of [aspect] (width / height) is drawn in [box] when its part
/// [crop] (shares of the page) is fitted (contained) and aligned with
/// [alignment]. With a crop the page is larger than its part and may reach
/// out of the box.
Rect croppedPageRect(Size box, double aspect, Alignment alignment, Rect crop) {
  final partAspect = aspect * crop.width / crop.height;
  final size = box.width / box.height > partAspect
      ? Size(box.height * partAspect, box.height)
      : Size(box.width, box.width / partAspect);
  final part = alignment.inscribe(size, Offset.zero & box);
  final width = part.width / crop.width;
  final height = part.height / crop.height;
  return Rect.fromLTWH(
    part.left - crop.left * width,
    part.top - crop.top * height,
    width,
    height,
  );
}
