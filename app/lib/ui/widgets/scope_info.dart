import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';

/// Whom a setting applies to.
enum SettingScope {
  /// Only the current user (personal overlay, ADR-0006).
  personal,

  /// One set; the whole band plays it like that.
  set,

  /// The band arrangement, used in all the band's sets (ADR-0025).
  band,

  /// The shared song, changed for everyone in the organization.
  song,
}

/// The icon of a scope, the same everywhere: a person, a set, the band, the
/// organization.
IconData settingScopeIcon(SettingScope scope) => switch (scope) {
  SettingScope.personal => Icons.person_outline,
  SettingScope.set => Icons.queue_music_outlined,
  SettingScope.band => Icons.groups_outlined,
  SettingScope.song => Icons.domain,
};

/// The sentence that tells whom [scope] applies to.
String settingScopeText(AppLocalizations l10n, SettingScope scope) =>
    switch (scope) {
      SettingScope.personal => l10n.scopePersonal,
      SettingScope.set => l10n.scopeSet,
      SettingScope.band => l10n.scopeBand,
      SettingScope.song => l10n.scopeSong,
    };

/// Small icon of the scope next to a label; it tells at a glance whom the
/// setting applies to (#1581).
///
/// The sentence shows on mouse hover and on tap (touch devices), so the UI
/// stays tidy while the explanation is always one gesture away.
class ScopeInfo extends StatelessWidget {
  const ScopeInfo(this.scope, {super.key});

  final SettingScope scope;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      key: ValueKey('scope-info-${scope.name}'),
      message: settingScopeText(l10n, scope),
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 5),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(
          settingScopeIcon(scope),
          size: 16,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The line below a heading that says whom everything under it applies to,
/// readable without a gesture (#1581).
class ScopeLine extends StatelessWidget {
  const ScopeLine(this.scope, {super.key});

  final SettingScope scope;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      settingScopeText(AppLocalizations.of(context), scope),
      key: ValueKey('scope-line-${scope.name}'),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Marks a control whose scope differs from the controls around it with a
/// small badge of the scope's icon in its corner (#1581): the one personal
/// choice in a row of a set, the one control of the live bar that changes
/// the set for the whole band.
///
/// The badge takes no input and is not announced: the control's tooltip
/// says whom it applies to.
class ScopeBadge extends StatelessWidget {
  const ScopeBadge({
    super.key,
    required this.scope,
    this.inset = 0,
    required this.child,
  });

  final SettingScope scope;

  /// How far the badge sits inside the corner of [child]: positive for a
  /// control with padding around its icon, negative to sit on its border.
  final double inset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        PositionedDirectional(
          end: inset,
          bottom: inset,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Container(
                key: ValueKey('scope-badge-${scope.name}'),
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  settingScopeIcon(scope),
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
