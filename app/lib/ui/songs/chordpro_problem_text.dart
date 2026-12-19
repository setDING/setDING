import 'package:chordpro/chordpro.dart';

import '../../l10n/generated/app_localizations.dart';

/// What is wrong with [problem] in [source], as the save dialog and the
/// editor text show it (#109, #1854); keys are written in [notation].
String chordProProblemText(
  AppLocalizations l10n,
  ChordProProblem problem, {
  required String source,
  required ChordNotation notation,
}) {
  final p = problem;
  String fittingKeys(KeyGuess guess) => [
    guess.key.format(notation),
    ?guess.alternative?.format(notation),
  ].join(' / ');
  return switch (p.kind) {
    ChordProProblemKind.unclosedDirective => l10n.problemUnclosedDirective(
      p.line,
    ),
    ChordProProblemKind.unclosedChord => l10n.problemUnclosedChord(p.line),
    ChordProProblemKind.unclosedEnvironment => l10n.problemUnclosedEnvironment(
      p.line,
    ),
    ChordProProblemKind.textAfterDirective => l10n.problemTextAfterDirective(
      p.line,
    ),
    ChordProProblemKind.invalidKey => l10n.problemInvalidKey(p.line),
    ChordProProblemKind.unknownChord => l10n.problemUnknownChord(
      p.line,
      source.substring(p.start, p.end),
    ),
    ChordProProblemKind.keyMismatch when p.capo > 0 =>
      l10n.problemKeyMismatchCapo(
        p.line,
        p.statedKey!.format(notation),
        p.capo,
        fittingKeys(p.fittingKeys!),
      ),
    ChordProProblemKind.keyMismatch => l10n.problemKeyMismatch(
      p.line,
      p.statedKey!.format(notation),
      fittingKeys(p.fittingKeys!),
    ),
  };
}
