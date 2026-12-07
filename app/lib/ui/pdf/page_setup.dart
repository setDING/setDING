import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:pdf/pdf.dart';

import '../../settings/settings.dart' show sharedPreferencesProvider;

/// Paper sizes offered by the PDF exports (ADR-0074 §4).
enum PaperSize {
  a4(PdfPageFormat.a4),
  a5(PdfPageFormat.a5),
  letter(PdfPageFormat.letter);

  const PaperSize(this.portrait);

  /// The page in portrait.
  final PdfPageFormat portrait;
}

/// Orientation of the pages of a PDF export (ADR-0074 §4).
enum PaperOrientation { portrait, landscape }

/// What a PDF export makes; each kind remembers its own page setup.
enum PdfKind {
  /// The printable set list (ADR-0013): landscape by default (#1650).
  setList(PdfPageSetup(orientation: PaperOrientation.landscape)),

  /// Song sheets (ADR-0074): portrait by default.
  songs(PdfPageSetup());

  const PdfKind(this.defaultSetup);

  final PdfPageSetup defaultSetup;
}

/// Paper size and orientation of a PDF export (ADR-0074 §4); A4 by default.
@immutable
class PdfPageSetup {
  const PdfPageSetup({
    this.paper = PaperSize.a4,
    this.orientation = PaperOrientation.portrait,
  });

  final PaperSize paper;
  final PaperOrientation orientation;

  /// The page format of the `pdf` package.
  PdfPageFormat get format => orientation == PaperOrientation.landscape
      ? paper.portrait.landscape
      : paper.portrait.portrait;

  PdfPageSetup copyWith({PaperSize? paper, PaperOrientation? orientation}) =>
      PdfPageSetup(
        paper: paper ?? this.paper,
        orientation: orientation ?? this.orientation,
      );

  /// Stored as `<paper>-<orientation>`, e.g. `a4-landscape`.
  String encode() => '${paper.name}-${orientation.name}';

  /// The setup stored by [encode]; null for anything else.
  static PdfPageSetup? decode(String? value) {
    final parts = value?.split('-');
    if (parts == null || parts.length != 2) return null;
    final paper = PaperSize.values.where((p) => p.name == parts[0]);
    final orientation = PaperOrientation.values.where(
      (o) => o.name == parts[1],
    );
    if (paper.isEmpty || orientation.isEmpty) return null;
    return PdfPageSetup(paper: paper.single, orientation: orientation.single);
  }

  @override
  bool operator ==(Object other) =>
      other is PdfPageSetup &&
      other.paper == paper &&
      other.orientation == orientation;

  @override
  int get hashCode => Object.hash(paper, orientation);

  @override
  String toString() => 'PdfPageSetup(${encode()})';
}

/// The page setup chosen last for a [PdfKind] on this device (ADR-0074 §4):
/// not a setting, not synced.
class PdfPageSetupNotifier extends Notifier<PdfPageSetup> {
  PdfPageSetupNotifier(this.kind);

  final PdfKind kind;

  String get _key => 'pdfPageSetup.${kind.name}';

  @override
  PdfPageSetup build() =>
      PdfPageSetup.decode(
        ref.watch(sharedPreferencesProvider).getString(_key),
      ) ??
      kind.defaultSetup;

  Future<void> choose(PdfPageSetup setup) async {
    state = setup;
    await ref.read(sharedPreferencesProvider).setString(_key, setup.encode());
  }
}

final pdfPageSetupProvider =
    NotifierProvider.family<PdfPageSetupNotifier, PdfPageSetup, PdfKind>(
      PdfPageSetupNotifier.new,
    );

/// Whether the set list PDF had the songs attached last time on this device
/// (ADR-0074 §7): off until chosen.
class PdfAttachSongsNotifier extends Notifier<bool> {
  static const _key = 'pdfAttachSongs';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_key) ?? false;

  Future<void> choose(bool attach) async {
    state = attach;
    await ref.read(sharedPreferencesProvider).setBool(_key, attach);
  }
}

final pdfAttachSongsProvider = NotifierProvider<PdfAttachSongsNotifier, bool>(
  PdfAttachSongsNotifier.new,
);
