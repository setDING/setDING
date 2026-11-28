import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../settings/settings.dart';
import '../widgets/docs_link.dart';
import '../settings_screen.dart';

/// The categories of the settings screen, in order.
/// The most used ones come first; the account and the organizations and
/// bands, set up once and rarely opened afterwards, come last.
enum SettingsCategory {
  general,
  display,
  songDisplay,
  musician,
  live,
  midi,
  about,
  account,
  bands,
  development,
}

/// A category another screen asked the settings to show (#911), e.g. a line
/// of the overview's readiness tile: [SettingsScreen] opens it and clears
/// the request. The caller switches to the settings tab.
class SettingsJumpNotifier extends Notifier<SettingsCategory?> {
  @override
  SettingsCategory? build() => null;

  void open(SettingsCategory category) => state = category;

  void clear() => state = null;
}

final settingsJumpProvider =
    NotifierProvider<SettingsJumpNotifier, SettingsCategory?>(
      SettingsJumpNotifier.new,
    );

/// The groups of the category list, in order: the personal settings (synced
/// with the account), the settings of this device (ADR-0027) and the account
/// with the organizations and bands, and in developer mode the test
/// features (#559).
enum SettingsCategoryGroup { personal, device, account, development }

/// What the settings screen shows of a category.
extension SettingsCategoryInfo on SettingsCategory {
  /// Personal or device settings; null for the account and the
  /// organizations and bands, which belong to the account.
  SettingSyncScope? get scope => switch (this) {
    SettingsCategory.account ||
    SettingsCategory.bands ||
    SettingsCategory.development => null,
    SettingsCategory.general ||
    SettingsCategory.musician ||
    SettingsCategory.display ||
    SettingsCategory.songDisplay => SettingSyncScope.personal,
    SettingsCategory.live ||
    SettingsCategory.midi ||
    SettingsCategory.about => SettingSyncScope.device,
  };

  SettingsCategoryGroup get group => switch (scope) {
    _ when this == SettingsCategory.development =>
      SettingsCategoryGroup.development,
    SettingSyncScope.personal => SettingsCategoryGroup.personal,
    SettingSyncScope.device => SettingsCategoryGroup.device,
    null => SettingsCategoryGroup.account,
  };

  IconData get icon => switch (this) {
    SettingsCategory.account => Icons.account_circle_outlined,
    SettingsCategory.bands => Icons.groups_outlined,
    SettingsCategory.general => Icons.tune,
    SettingsCategory.musician => Icons.music_note_outlined,
    SettingsCategory.display => Icons.text_fields,
    SettingsCategory.songDisplay => Icons.palette_outlined,
    SettingsCategory.live => Icons.play_circle_outline,
    SettingsCategory.midi => Icons.piano_outlined,
    SettingsCategory.about => Icons.info_outline,
    SettingsCategory.development => Icons.science_outlined,
  };

  /// The page of the user documentation about the category (#993); null
  /// for the test features, which have none.
  DocsPage? get docs => switch (this) {
    SettingsCategory.account => DocsPage.account,
    SettingsCategory.bands => DocsPage.organizations,
    SettingsCategory.general ||
    SettingsCategory.about => DocsPage.settingsGeneral,
    SettingsCategory.musician ||
    SettingsCategory.display ||
    SettingsCategory.live => DocsPage.settingsDisplay,
    SettingsCategory.songDisplay => DocsPage.songDisplay,
    SettingsCategory.midi => DocsPage.keyboard,
    SettingsCategory.development => null,
  };

  String title(AppLocalizations l10n) => switch (this) {
    SettingsCategory.account => l10n.settingsSectionAccount,
    SettingsCategory.bands => l10n.settingsSectionBands,
    SettingsCategory.general => l10n.settingsSectionGeneral,
    SettingsCategory.musician => l10n.settingsSectionMusician,
    SettingsCategory.display => l10n.settingsSectionDisplay,
    SettingsCategory.songDisplay => l10n.settingsSectionSongDisplay,
    SettingsCategory.live => l10n.settingsSectionLive,
    SettingsCategory.midi => l10n.settingsSectionMidi,
    SettingsCategory.about => l10n.settingsSectionStorage,
    SettingsCategory.development => l10n.settingsSectionDevelopment,
  };

  /// Whether the category is listed: the organizations and bands only for
  /// signed-in users (what they may do there depends on their roles), the
  /// test features only in developer mode (#559).
  bool visible({
    required bool signedIn,
    required bool developer,
    required bool keyboard,
  }) => switch (this) {
    SettingsCategory.bands => signedIn,
    SettingsCategory.development => developer,
    // The keyboard MIDI settings only for keyboard players (ADR-0039).
    SettingsCategory.midi => keyboard,
    _ => true,
  };

  String hint(AppLocalizations l10n) => switch (this) {
    SettingsCategory.account => l10n.settingsCategoryAccountHint,
    SettingsCategory.bands => l10n.settingsCategoryBandsHint,
    SettingsCategory.general => l10n.settingsCategoryGeneralHint,
    SettingsCategory.musician => l10n.settingsCategoryMusicianHint,
    SettingsCategory.display => l10n.settingsCategoryDisplayHint,
    SettingsCategory.songDisplay => l10n.settingsCategorySongDisplayHint,
    SettingsCategory.live => l10n.settingsCategoryLiveHint,
    SettingsCategory.midi => l10n.settingsCategoryMidiHint,
    SettingsCategory.about => l10n.settingsCategoryAboutHint,
    SettingsCategory.development => l10n.settingsCategoryDevelopmentHint,
  };
}
