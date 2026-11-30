import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../pdf/page_setup.dart';
import 'section_header.dart';

/// Paper size and orientation of a PDF export (ADR-0074 §4), for the
/// *Export …* dialogs: a section *Page* with two segmented buttons.
class PageSetupChoice extends StatelessWidget {
  const PageSetupChoice({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
  });

  final PdfPageSetup value;
  final ValueChanged<PdfPageSetup> onChanged;

  /// Heading of the section; null = *Page*.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title ?? l10n.pdfPageSetup,
          padding: SectionHeader.insetPadding,
        ),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<PaperSize>(
            key: const Key('pdf-paper'),
            showSelectedIcon: false,
            segments: [
              for (final paper in PaperSize.values)
                ButtonSegment(
                  value: paper,
                  label: Text(switch (paper) {
                    PaperSize.a4 => 'A4',
                    PaperSize.a5 => 'A5',
                    PaperSize.letter => l10n.pdfPaperLetter,
                  }, key: Key('pdf-paper-${paper.name}')),
                ),
            ],
            selected: {value.paper},
            onSelectionChanged: (v) =>
                onChanged(value.copyWith(paper: v.single)),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<PaperOrientation>(
            key: const Key('pdf-orientation'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: PaperOrientation.portrait,
                icon: const Icon(Icons.crop_portrait),
                label: Text(
                  l10n.pdfPortrait,
                  key: const Key('pdf-orientation-portrait'),
                ),
              ),
              ButtonSegment(
                value: PaperOrientation.landscape,
                icon: const Icon(Icons.crop_landscape),
                label: Text(
                  l10n.pdfLandscape,
                  key: const Key('pdf-orientation-landscape'),
                ),
              ),
            ],
            selected: {value.orientation},
            onSelectionChanged: (v) =>
                onChanged(value.copyWith(orientation: v.single)),
          ),
        ),
      ],
    );
  }
}

/// The orientation of a second kind of pages in the same PDF, e.g. the song
/// sheets attached to a set list (ADR-0074 §7), with [label] above it.
class OrientationChoice extends StatelessWidget {
  const OrientationChoice({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.buttonKey,
  });

  final String label;
  final PaperOrientation value;

  /// Key of the segmented button, for tests.
  final Key? buttonKey;
  final ValueChanged<PaperOrientation> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(label, style: theme.textTheme.bodyMedium),
        ),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<PaperOrientation>(
            key: buttonKey,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: PaperOrientation.portrait,
                icon: const Icon(Icons.crop_portrait),
                label: Text(l10n.pdfPortrait),
              ),
              ButtonSegment(
                value: PaperOrientation.landscape,
                icon: const Icon(Icons.crop_landscape),
                label: Text(l10n.pdfLandscape),
              ),
            ],
            selected: {value},
            onSelectionChanged: (v) => onChanged(v.single),
          ),
        ),
      ],
    );
  }
}
