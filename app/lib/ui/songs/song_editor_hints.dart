import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// Hint above the editor that the song has CCLI bar lines that can be
/// converted to grid sections (#481).
class CcliGridHint extends StatelessWidget {
  const CcliGridHint({
    super.key,
    required this.count,
    required this.onConvert,
    required this.onHide,
  });

  final int count;
  final VoidCallback onConvert;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) => _ConvertHint(
    icon: Icons.grid_on,
    message: AppLocalizations.of(context).ccliGridsHint(count),
    onConvert: onConvert,
    onHide: onHide,
  );
}

/// Hint above the editor that grid rows have more than four bars and can be
/// split at bar lines into rows of about equal length (#1426), as the song
/// PDF prints them.
class LongGridRowHint extends StatelessWidget {
  const LongGridRowHint({
    super.key,
    required this.count,
    required this.onConvert,
    required this.onHide,
  });

  final int count;
  final VoidCallback onConvert;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ConvertHint(
      icon: Icons.view_week_outlined,
      message: l10n.longGridRowsHint(count),
      action: l10n.split,
      onConvert: onConvert,
      onHide: onHide,
    );
  }
}

/// Hint above the editor that the song ends with the CCLI footer of
/// SongSelect, which would be shown as lyrics (#785).
class CcliFooterHint extends StatelessWidget {
  const CcliFooterHint({
    super.key,
    required this.onRemove,
    required this.onHide,
  });

  final VoidCallback onRemove;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ConvertHint(
      icon: Icons.copyright,
      message: l10n.ccliFooterHint,
      action: l10n.remove,
      onConvert: onRemove,
      onHide: onHide,
    );
  }
}

/// Hint above the editor that section labels are in the short form
/// `{start_of_verse: Verse 1}` and can be converted to the attribute form
/// the ChordPro specification recommends (#672).
class LegacyLabelHint extends StatelessWidget {
  const LegacyLabelHint({
    super.key,
    required this.count,
    required this.onConvert,
    required this.onHide,
  });

  final int count;
  final VoidCallback onConvert;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) => _ConvertHint(
    icon: Icons.label_outline,
    message: AppLocalizations.of(context).legacyLabelsHint(count),
    onConvert: onConvert,
    onHide: onHide,
  );
}

/// Hint above the editor that sections are marked with comment headings
/// such as `{comment: Verse 1}` (SongSelect) and can become section
/// environments (#963).
class CommentHeadingHint extends StatelessWidget {
  const CommentHeadingHint({
    super.key,
    required this.count,
    required this.onConvert,
    required this.onHide,
  });

  final int count;
  final VoidCallback onConvert;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) => _ConvertHint(
    icon: Icons.view_agenda_outlined,
    message: AppLocalizations.of(context).commentHeadingsHint(count),
    onConvert: onConvert,
    onHide: onHide,
  );
}

/// Hint above the editor that the song has the SongSelect directives
/// `{ccli}` and `{ccli_license}`, which the ChordPro specification does not
/// define (#777): converting renames `{ccli}` to `{x_ccli}` and removes
/// `{ccli_license}`, as the import does.
class SongSelectDirectiveHint extends StatelessWidget {
  const SongSelectDirectiveHint({
    super.key,
    required this.count,
    required this.onConvert,
    required this.onHide,
  });

  final int count;
  final VoidCallback onConvert;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) => _ConvertHint(
    icon: Icons.rule,
    message: AppLocalizations.of(context).songSelectDirectivesHint(count),
    onConvert: onConvert,
    onHide: onHide,
  );
}

/// Hint above the editor that section labels are German, such as
/// `Vers 1` or `Refrain`, and can be translated to English (#1413), since
/// section names are English (ADR-0008).
class GermanLabelHint extends StatelessWidget {
  const GermanLabelHint({
    super.key,
    required this.count,
    required this.onConvert,
    required this.onHide,
  });

  final int count;
  final VoidCallback onConvert;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ConvertHint(
      icon: Icons.translate,
      message: l10n.germanLabelsHint(count),
      action: l10n.translate,
      onConvert: onConvert,
      onHide: onHide,
    );
  }
}

/// Hint above the editor that the song writes tags differently than the
/// library, e.g. `rock` for `Rock` (#1551); the action takes over the
/// library's spelling, so the library keeps one spelling per tag.
class TagSpellingHint extends StatelessWidget {
  const TagSpellingHint({
    super.key,
    required this.spellings,
    required this.onAdopt,
    required this.onHide,
  });

  /// The song's spelling and the library's, per tag; the hint names the
  /// library's.
  final List<({String tag, String known})> spellings;
  final VoidCallback onAdopt;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ConvertHint(
      icon: Icons.sell_outlined,
      message: l10n.tagSpellingHint(
        [for (final s in spellings) s.known].join(', '),
      ),
      action: l10n.tagSpellingAdopt,
      onConvert: onAdopt,
      onHide: onHide,
    );
  }
}

/// A hint above the editor with a conversion and a button to hide it.
class _ConvertHint extends StatelessWidget {
  const _ConvertHint({
    required this.icon,
    required this.message,
    this.action,
    required this.onConvert,
    required this.onHide,
  });

  final IconData icon;
  final String message;

  /// Label of the action button; "Convert" by default.
  final String? action;
  final VoidCallback onConvert;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.onTertiaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: scheme.onTertiaryContainer),
              ),
            ),
            TextButton(
              onPressed: onConvert,
              child: Text(action ?? l10n.convert),
            ),
            IconButton(
              tooltip: l10n.hideHint,
              icon: const Icon(Icons.close),
              color: scheme.onTertiaryContainer,
              onPressed: onHide,
            ),
          ],
        ),
      ),
    );
  }
}
