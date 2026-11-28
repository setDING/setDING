import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/generated/app_localizations.dart';
import '../settings/settings.dart';
import '../sync/auth_providers.dart';
import '../sync/update_check.dart';
import 'widgets/breakpoint_builder.dart';
import 'widgets/docs_link.dart';
import 'widgets/section_header.dart';
import 'routes.dart';
import 'settings/settings_category.dart';
import 'settings/settings_category_content.dart';
import 'settings/settings_scope.dart';

export 'settings/settings_category.dart'
    show SettingsCategory, SettingsJumpNotifier, settingsJumpProvider;
export 'settings/instrument_tiles.dart'
    show instrumentNames, instrumentLabel, voiceIsInstrument;
export 'settings/settings_scope.dart' show scopeIcon;

/// Settings (layer 4, ADR-0006), grouped into categories: the personal
/// settings (synced with the account) and the settings of this device
/// (ADR-0027), so it is clear which are synced, and at the bottom the account
/// and, when signed in, the organizations and bands.
///
/// On wide screens the categories are listed on the left and the selected one
/// is shown next to them; on narrow screens the overview lists the categories
/// and each one opens as its own page.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  /// Minimum width for showing the categories and their content side by side.
  static const wideLayoutWidth = 640.0;

  /// The page of [category] by itself, at `/settings/<category>`.
  static Widget categoryPage(SettingsCategory category) =>
      _CategoryPage(category: category);

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  SettingsCategory _selected = SettingsCategory.values.first;

  /// The layout of the last build: categories and content side by side.
  bool _wide = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(settingsJumpProvider, (_, category) {
      if (category == null) return;
      // After the frame, when the tab is shown and the layout is known.
      WidgetsBinding.instance.addPostFrameCallback((_) => _jump(category));
    }, fireImmediately: true);
  }

  /// Shows [category]: selected next to the list on wide screens, as its
  /// own page on narrow ones.
  void _jump(SettingsCategory category) {
    if (!mounted || ref.read(settingsJumpProvider) != category) return;
    ref.read(settingsJumpProvider.notifier).clear();
    if (_wide) {
      setState(() => _selected = category);
    } else {
      context.push(AppPaths.settingsCategory(category));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // After signing out the organizations and bands are no longer listed.
    final signedIn = ref.watch(authProvider.select((u) => u != null));
    final (developer, keyboard) = ref.watch(
      settingsProvider.select((s) => (s.developerMode, s.isKeyboard)),
    );
    final selected =
        _selected.visible(
          signedIn: signedIn,
          developer: developer,
          keyboard: keyboard,
        )
        ? _selected
        : SettingsCategory.values.first;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: BreakpointBuilder(
        select: (constraints) =>
            constraints.maxWidth >= SettingsScreen.wideLayoutWidth,
        builder: (context, wide) {
          _wide = wide;
          if (!wide) {
            return _CategoryList(
              onSelected: (c) => context.push(AppPaths.settingsCategory(c)),
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 300,
                child: _CategoryList(
                  selected: selected,
                  onSelected: (c) => setState(() => _selected = c),
                ),
              ),
              const VerticalDivider(width: 1),
              // The full width of the pane: wide enough, the sections flow
              // into two columns (SettingsSections, #774).
              Expanded(
                child: SettingsCategoryContent(
                  key: ValueKey(selected),
                  category: selected,
                  showTitle: true,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The list of categories; [selected] is highlighted in the wide layout.
class _CategoryList extends ConsumerWidget {
  const _CategoryList({required this.onSelected, this.selected});

  final SettingsCategory? selected;
  final ValueChanged<SettingsCategory> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final narrow = selected == null;
    final signedIn = ref.watch(authProvider.select((u) => u != null));
    final (developer, keyboard) = ref.watch(
      settingsProvider.select((s) => (s.developerMode, s.isKeyboard)),
    );
    final update = ref.watch(updateCheckProvider) != null;
    final items = <Widget>[];
    SettingsCategoryGroup? group;
    for (final c in SettingsCategory.values) {
      if (!c.visible(
        signedIn: signedIn,
        developer: developer,
        keyboard: keyboard,
      )) {
        continue;
      }
      if (c.group != group) {
        group = c.group;
        items.add(_GroupHeader(c.group));
      }
      items.add(
        ListTile(
          key: Key('settings-category-${c.name}'),
          leading: Badge(
            isLabelVisible: update && c == SettingsCategory.about,
            child: Icon(c.icon),
          ),
          title: Text(c.title(l10n)),
          subtitle: Text(c.hint(l10n)),
          trailing: narrow ? const Icon(Icons.chevron_right) : null,
          selected: c == selected,
          onTap: () => onSelected(c),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: items,
    );
  }
}

/// A category opened as its own page (narrow layout).
class _CategoryPage extends StatelessWidget {
  const _CategoryPage({required this.category});

  final SettingsCategory category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(category.title(l10n)),
        actions: [
          if (category.docs case final docs?)
            DocsHelpButton(
              key: const Key('settings-category-docs'),
              page: docs,
              topic: category.title(l10n),
            ),
        ],
      ),
      body: SettingsCategoryContent(category: category),
    );
  }
}

/// Heading of a group of categories in the category list.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.group);

  final SettingsCategoryGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionHeader(
      key: Key('settings-group-${group.name}'),
      icon: switch (group) {
        SettingsCategoryGroup.personal => scopeIcon(SettingSyncScope.personal),
        SettingsCategoryGroup.device => scopeIcon(SettingSyncScope.device),
        SettingsCategoryGroup.account => Icons.account_circle_outlined,
        SettingsCategoryGroup.development => Icons.science_outlined,
      },
      switch (group) {
        SettingsCategoryGroup.personal => l10n.settingsGroupPersonal,
        SettingsCategoryGroup.device => l10n.settingsGroupDevice,
        SettingsCategoryGroup.account => l10n.settingsGroupAccount,
        SettingsCategoryGroup.development => l10n.settingsGroupDevelopment,
      },
    );
  }
}
