import 'dart:math' as math;

import 'package:chordpro/chordpro.dart' hide Key;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../data/database.dart' show NoteSpace, VerseChords;
import '../../settings/settings.dart';
import '../../projection/projection_controller.dart'
    show projectionSupportedProvider;
import '../../sync/auth_providers.dart';
import '../account/account_section.dart';
import '../account/person_name_form.dart' show nameFormatLabel;
import '../bands/bands_settings.dart';
import 'latency_calibration.dart';
import 'midi_settings.dart';
import '../live/page_turner.dart' show pageTurnerInUseProvider;
import 'page_turner_settings.dart';
import 'projection_settings.dart';
import 'settings_layout.dart';
import 'song_display_settings.dart';
import '../render/chord_diagram.dart'
    show DiagramInstrument, ViolinChords, diagramInstrumentFor;
import '../widgets/chord_view_picker.dart' show chordViewLabel;
import '../widgets/verse_chords_picker.dart' show verseChordsLabel;
import '../widgets/click_pickers.dart' show subdivisionLabel;
import '../widgets/note_space_picker.dart' show noteSpaceIcon, noteSpaceLabel;
import '../widgets/docs_link.dart';
import '../routes.dart';
import 'settings_category.dart';
import 'settings_scope.dart';
import 'settings_search.dart';
import 'settings_about.dart';
import 'accent_tile.dart';
import 'instrument_tiles.dart';

/// The settings of one category.
class SettingsCategoryContent extends ConsumerWidget {
  const SettingsCategoryContent({
    super.key,
    required this.category,
    this.showTitle = false,
    this.option,
  });

  final SettingsCategory category;
  final bool showTitle;

  /// The title of an option to scroll to, found by the search (#1462).
  final String? option;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    final children = switch (category) {
      SettingsCategory.account => [
        const AccountSection(),
        if (ref.watch(authProvider) != null)
          SettingsChoice(
            icon: Icons.sync,
            title: l10n.settingsSyncMode,
            value: s.syncMode,
            options: {
              SyncMode.automatic: l10n.syncModeAutomatic,
              SyncMode.onStart: l10n.syncModeOnStart,
              SyncMode.manual: l10n.syncModeManual,
            },
            onChanged: (v) => notifier.update((s) => s.copyWith(syncMode: v)),
            hint: switch (s.syncMode) {
              SyncMode.automatic => l10n.syncModeAutomaticHint,
              SyncMode.onStart => l10n.syncModeOnStartHint,
              SyncMode.manual => l10n.syncModeManualHint,
            },
          ),
        // Danger zone at the end of the page (ADR-0052).
        if (ref.watch(authProvider) != null)
          SettingsSection(
            title: l10n.dangerZone,
            danger: true,
            children: const [DeleteAccountTile()],
          ),
      ],
      SettingsCategory.bands => [
        SettingsSection(
          title: l10n.settingsHeadingPeople,
          children: [
            SettingsDropdown(
              dropdownKey: const Key('settings-name-format'),
              icon: Icons.badge_outlined,
              title: l10n.settingsNameFormat,
              hint: l10n.settingsNameFormatHint,
              value: s.nameFormat,
              options: {
                for (final f in NameFormat.values) f: nameFormatLabel(l10n, f),
              },
              onChanged: (v) =>
                  notifier.update((s) => s.copyWith(nameFormat: v)),
            ),
          ],
        ),
        const BandsSettings(),
      ],
      SettingsCategory.general => [
        SettingsSections([
          SettingsSection(
            title: l10n.settingsHeadingLanguageTheme,
            children: [
              SettingsDropdown(
                dropdownKey: const Key('settings-language'),
                icon: Icons.language,
                title: l10n.settingsLanguage,
                value: s.language,
                options: {
                  LanguageMode.system: l10n.languageSystem,
                  LanguageMode.de: l10n.languageDe,
                  LanguageMode.en: l10n.languageEn,
                  LanguageMode.fr: l10n.languageFr,
                  LanguageMode.it: l10n.languageIt,
                  LanguageMode.es: l10n.languageEs,
                  LanguageMode.pt: l10n.languagePt,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(language: v)),
              ),
              SettingsChoice(
                icon: Icons.brightness_6_outlined,
                title: l10n.settingsTheme,
                value: s.themeMode,
                options: {
                  ThemeMode.system: l10n.themeSystem,
                  ThemeMode.light: l10n.themeLight,
                  ThemeMode.dark: l10n.themeDark,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(themeMode: v)),
              ),
              SettingsChoice(
                tileKey: const Key('settings-first-day-of-week'),
                icon: Icons.calendar_view_week_outlined,
                title: l10n.settingsFirstDayOfWeek,
                value: s.firstDayOfWeek,
                options: {
                  FirstDayOfWeek.auto: l10n.firstDayOfWeekAuto,
                  FirstDayOfWeek.monday: l10n.firstDayOfWeekMonday,
                  FirstDayOfWeek.sunday: l10n.firstDayOfWeekSunday,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(firstDayOfWeek: v)),
              ),
              AccentTile(
                value: s.accent,
                onChanged: (v) => notifier.update((s) => s.copyWith(accent: v)),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsHeadingEditor,
            children: [
              ListTile(
                key: const Key('settings-editor-font-size'),
                leading: const Icon(Icons.format_size),
                title: Text(l10n.settingsEditorFontSize),
                subtitle: Slider(
                  value: s.editorFontSize,
                  min: AppSettings.minEditorFontSize,
                  max: AppSettings.maxEditorFontSize,
                  divisions:
                      (AppSettings.maxEditorFontSize -
                              AppSettings.minEditorFontSize)
                          .round(),
                  label: s.editorFontSize.round().toString(),
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(editorFontSize: v)),
                ),
                trailing: Text('${s.editorFontSize.round()}'),
              ),
              SettingsSwitch(
                tileKey: const Key('settings-editor-typing-aids'),
                icon: Icons.auto_fix_high_outlined,
                title: l10n.settingsEditorTypingAids,
                hint: l10n.settingsEditorTypingAidsHint,
                value: s.editorTypingAids,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(editorTypingAids: v)),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsHeadingAdvanced,
            children: [
              SettingsSwitch(
                tileKey: const Key('settings-developer-mode'),
                icon: Icons.code,
                title: l10n.settingsDeveloperMode,
                hint: l10n.settingsDeveloperModeHint,
                value: s.developerMode,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(developerMode: v)),
              ),
            ],
          ),
        ]),
      ],
      SettingsCategory.songDisplay => [const SongDisplaySettings()],
      SettingsCategory.musician => [
        SettingsSections([
          SettingsSection(
            title: l10n.settingsHeadingInstrument,
            children: [
              InstrumentTile(settings: s, notifier: notifier),
              VoiceTile(settings: s, notifier: notifier),
              SettingsChoice(
                icon: Icons.grid_view_outlined,
                title: l10n.settingsDiagrams,
                value: s.diagrams,
                options: {
                  DiagramsPosition.off: l10n.diagramsOff,
                  DiagramsPosition.top: l10n.diagramsTop,
                  DiagramsPosition.bottom: l10n.diagramsBottom,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(diagrams: v)),
                hint: l10n.settingsDiagramsHint,
              ),
              SettingsSwitch(
                tileKey: const Key('chordTones'),
                icon: Icons.music_note_outlined,
                title: l10n.settingsChordTones,
                hint: l10n.settingsChordTonesHint,
                value: s.chordTones,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(chordTones: v)),
              ),
              if (diagramInstrumentFor(s.instrument) == DiagramInstrument.bass)
                SettingsChoice(
                  tileKey: const Key('bassStrings'),
                  icon: Icons.linear_scale,
                  title: l10n.settingsBassStrings,
                  value: s.bassStrings,
                  options: {
                    for (final n in AppSettings.bassStringCounts)
                      n: l10n.bassStringCount(n),
                  },
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(bassStrings: v)),
                  hint: l10n.settingsBassStringsHint,
                ),
              if (diagramInstrumentFor(s.instrument).fretless)
                SettingsChoice(
                  tileKey: const Key('violinChords'),
                  icon: Icons.linear_scale,
                  title: l10n.settingsViolinChords,
                  value: s.violinChords,
                  options: {
                    ViolinChords.doubleStop: l10n.violinChordsDoubleStop,
                    ViolinChords.fullChord: l10n.violinChordsFullChord,
                  },
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(violinChords: v)),
                  hint: l10n.settingsViolinChordsHint,
                ),
            ],
          ),
          _beatSection(l10n, s, notifier),
        ]),
      ],
      SettingsCategory.display => [
        SettingsSections([
          SettingsSection(
            title: l10n.settingsHeadingChords,
            children: [
              SettingsChoice(
                icon: Icons.abc,
                title: l10n.settingsNotation,
                value: s.notation,
                options: {
                  ChordNotation.international: l10n.notationInternational,
                  ChordNotation.german: l10n.notationGerman,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(notation: v)),
              ),
              SettingsChoice(
                tileKey: const Key('settings-chord-view'),
                icon: Icons.numbers,
                title: l10n.settingsChordView,
                hint: l10n.settingsChordViewHint,
                link: DocsLink(
                  key: const Key('chord-view-docs'),
                  page: DocsPage.chordViews,
                  label: l10n.chordViewDocs,
                ),
                value: s.chordView,
                options: {
                  for (final view in ChordView.values)
                    view: chordViewLabel(l10n, view),
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(chordView: v)),
              ),
              SettingsChoice(
                tileKey: const Key('settings-numeral-spelling'),
                icon: Icons.text_fields,
                title: l10n.settingsNumeralSpelling,
                hint: l10n.settingsNumeralSpellingHint,
                value: s.numeralSpelling,
                options: {
                  NumeralSpelling.casing: l10n.numeralSpellingCasing,
                  NumeralSpelling.chordSymbol: l10n.numeralSpellingChordSymbol,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(numeralSpelling: v)),
              ),
              SettingsChoice(
                icon: Icons.text_format,
                title: l10n.settingsChordStyle,
                value: s.chordStyle,
                options: {
                  ChordStyle.asWritten: l10n.chordStyleAsWritten,
                  ChordStyle.standard: l10n.chordStyleStandard,
                  ChordStyle.jazz: l10n.chordStyleJazz,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(chordStyle: v)),
                hint: l10n.settingsChordStyleHint,
              ),
              SettingsSwitch(
                icon: Icons.superscript,
                title: l10n.settingsChordSuperscript,
                hint: l10n.settingsChordSuperscriptHint,
                value: s.chordSuperscript,
                onChanged: s.chordStyle == ChordStyle.asWritten
                    ? null
                    : (v) => notifier.update(
                        (s) => s.copyWith(chordSuperscript: v),
                      ),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsHeadingContent,
            children: [
              SettingsChoice(
                icon: Icons.lyrics_outlined,
                title: l10n.settingsDisplayMode,
                value: s.displayMode,
                options: {
                  DisplayMode.lyricsAndChords: l10n.displayLyricsAndChords,
                  DisplayMode.lyricsOnly: l10n.displayLyricsOnly,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(displayMode: v)),
              ),
              SettingsChoice(
                icon: Icons.repeat,
                title: l10n.settingsChorusRepeat,
                value: s.chorusRepeat,
                options: {
                  ChorusRepeat.auto: l10n.chorusRepeatAuto,
                  ChorusRepeat.full: l10n.chorusRepeatFull,
                  ChorusRepeat.label: l10n.chorusRepeatLabel,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(chorusRepeat: v)),
                hint: l10n.settingsChorusRepeatHint,
              ),
              SettingsSwitch(
                tileKey: const Key('settings-repeated-chorus-once'),
                icon: Icons.filter_1_outlined,
                title: l10n.settingsRepeatedChorusOnce,
                hint: l10n.settingsRepeatedChorusOnceHint,
                value: s.repeatedChorusOnce,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(repeatedChorusOnce: v)),
              ),
              SettingsSwitch(
                tileKey: const Key('settings-show-outside-sequence'),
                icon: Icons.visibility_outlined,
                title: l10n.settingsShowOutsideSequence,
                hint: l10n.settingsShowOutsideSequenceHint,
                value: s.showOutsideSequence,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(showOutsideSequence: v)),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsHeadingSetNotes,
            children: [
              SettingsSwitch(
                icon: Icons.linear_scale,
                title: l10n.settingsSetProgress,
                hint: l10n.settingsSetProgressHint,
                value: s.setProgress,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(setProgress: v)),
              ),
              // Freehand annotations (ADR-0032).
              SettingsSwitch(
                tileKey: const Key('settings-show-annotations'),
                icon: Icons.draw_outlined,
                title: l10n.settingsShowAnnotations,
                hint: l10n.settingsShowAnnotationsHint,
                value: s.showAnnotations,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(showAnnotations: v)),
              ),
            ],
          ),
        ]),
      ],
      SettingsCategory.live => [
        SettingsSections([
          SettingsSection(
            title: l10n.settingsHeadingScreen,
            children: [
              ListTile(
                leading: const Icon(Icons.format_size),
                title: Text(l10n.settingsFontSize),
                subtitle: Slider(
                  value: s.fontSize,
                  min: AppSettings.minFontSize,
                  max: AppSettings.maxFontSize,
                  divisions: (AppSettings.maxFontSize - AppSettings.minFontSize)
                      .round(),
                  label: s.fontSize.round().toString(),
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(fontSize: v)),
                ),
                trailing: Text('${s.fontSize.round()}'),
              ),
              SettingsSwitch(
                icon: Icons.fit_screen_outlined,
                title: l10n.settingsAutoFit,
                hint: l10n.settingsAutoFitHint,
                value: s.autoFit,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(autoFit: v)),
              ),
              // Space for notes below the sequence of songs without an own
              // choice (ADR-0082); synced with the account.
              SettingsChoice(
                tileKey: const Key('settings-note-space'),
                icon: noteSpaceIcon,
                title: l10n.noteSpace,
                hint: l10n.settingsNoteSpaceHint,
                value: s.noteSpace,
                options: {
                  for (final space in NoteSpace.values)
                    space: noteSpaceLabel(l10n, space),
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(noteSpace: v)),
              ),
              SettingsChoice(
                icon: Icons.view_column_outlined,
                title: l10n.settingsColumns,
                value: s.columns,
                options: {
                  ColumnMode.auto: l10n.columnsAuto,
                  ColumnMode.one: l10n.columnsOne,
                  ColumnMode.two: l10n.columnsTwo,
                  ColumnMode.three: l10n.columnsThree,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(columns: v)),
                hint: l10n.settingsColumnsHint,
              ),
              // Verses and choruses of songs without an own choice
              // (ADR-0040, #1493).
              SettingsChoice(
                tileKey: const Key('settings-verse-chords'),
                icon: Icons.table_rows_outlined,
                title: l10n.verseChords,
                hint: l10n.settingsVerseChordsHint,
                value: s.verseChords,
                options: {
                  for (final mode in VerseChords.values)
                    mode: verseChordsLabel(l10n, mode),
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(verseChords: v)),
              ),
              SettingsSwitch(
                tileKey: const Key('settings-stacked-choruses'),
                icon: Icons.repeat_on_outlined,
                title: l10n.chorusesStacked,
                hint: l10n.settingsChorusesStackedHint,
                value: s.stackedChoruses,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(stackedChoruses: v)),
              ),
              SettingsChoice(
                icon: Icons.dark_mode_outlined,
                title: l10n.settingsLiveAppearance,
                value: s.liveAppearance,
                options: {
                  LiveAppearance.app: l10n.liveAppearanceApp,
                  LiveAppearance.dark: l10n.liveAppearanceDark,
                  LiveAppearance.black: l10n.liveAppearanceBlack,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(liveAppearance: v)),
                hint: l10n.settingsLiveAppearanceHint,
              ),
              // Time of day and playing time in live mode (#1505).
              SettingsSwitch(
                tileKey: const Key('settings-live-clock'),
                icon: Icons.schedule,
                title: l10n.settingsLiveClock,
                hint: l10n.settingsLiveClockHint,
                value: s.liveClock,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(liveClock: v)),
              ),
              if (s.liveClock)
                SettingsChoice(
                  tileKey: const Key('settings-live-clock-format'),
                  icon: Icons.pin_outlined,
                  title: l10n.settingsLiveClockFormat,
                  value: s.liveClockFormat,
                  options: {
                    ClockFormat.system: l10n.clockFormatSystem,
                    ClockFormat.h24: l10n.clockFormat24,
                    ClockFormat.h12: l10n.clockFormat12,
                  },
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(liveClockFormat: v)),
                ),
              SettingsSwitch(
                tileKey: const Key('settings-live-elapsed'),
                icon: Icons.timer_outlined,
                title: l10n.settingsLiveElapsed,
                hint: l10n.settingsLiveElapsedHint,
                value: s.liveElapsed,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(liveElapsed: v)),
              ),
              // Battery level in live mode (#1515).
              SettingsSwitch(
                tileKey: const Key('settings-live-battery'),
                icon: Icons.battery_std,
                title: l10n.settingsLiveBattery,
                hint: l10n.settingsLiveBatteryHint,
                value: s.liveBattery,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(liveBattery: v)),
              ),
            ],
          ),
          SettingsSection(
            title: l10n.settingsHeadingControls,
            children: [
              SettingsChoice(
                icon: Icons.auto_stories_outlined,
                title: l10n.settingsPageTurn,
                value: s.pageTurn,
                options: {
                  PageTurnMode.full: l10n.pageTurnFull,
                  PageTurnMode.half: l10n.pageTurnHalf,
                },
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(pageTurn: v)),
                hint: l10n.settingsPageTurnHint,
              ),
              // Whether a page turner is used (#930), and the paired one
              // (ADR-0057).
              const PageTurnerUseSwitch(),
              if (ref.watch(pageTurnerInUseProvider)) const PageTurnerTile(),
              // Freehand annotations (ADR-0032).
              SettingsSwitch(
                tileKey: const Key('settings-annotation-finger'),
                icon: Icons.gesture,
                title: l10n.settingsAnnotationFinger,
                hint: l10n.settingsAnnotationFingerHint,
                value: s.annotationFinger,
                onChanged: (v) =>
                    notifier.update((s) => s.copyWith(annotationFinger: v)),
              ),
              // Space for the beat instead of turning (#969, ADR-0026).
              if (s.beatEnabled)
                SettingsSwitch(
                  tileKey: const Key('settings-space-starts-beat'),
                  icon: Icons.space_bar,
                  title: l10n.settingsSpaceStartsBeat,
                  hint: l10n.settingsSpaceStartsBeatHint,
                  value: s.spaceStartsBeat,
                  onChanged: (v) =>
                      notifier.update((s) => s.copyWith(spaceStartsBeat: v)),
                ),
            ],
          ),
          if (s.playClick) _clickDeviceSection(l10n, s, notifier),
          // The lyrics projection (ADR-0068), native apps only.
          if (ref.watch(projectionSupportedProvider))
            const ProjectionSettings(),
        ]),
      ],
      // MIDI program changes to a keyboard (ADR-0039).
      SettingsCategory.midi => [const MidiSettings()],
      SettingsCategory.about => [const SettingsAboutSections()],
      SettingsCategory.development => [
        const _ExperimentalNote(),
        SettingsSections([
          SettingsSection(
            title: l10n.settingsHeadingPrototypes,
            children: [
              // Prototype of MIDI program changes (ADR-0039, #512).
              ListTile(
                key: const Key('settings-midi-test'),
                leading: const Icon(Icons.piano_outlined),
                title: Text(l10n.midiTestTitle),
                subtitle: Text(l10n.midiTestTileHint),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppPaths.midiTest),
              ),
              // Prototype of a set as a ProPresenter playlist (ADR-0086,
              // #1806).
              ListTile(
                key: const Key('settings-propresenter-test'),
                leading: const Icon(Icons.cast_outlined),
                title: Text(l10n.proPresenterTestTitle),
                subtitle: Text(l10n.proPresenterTestTileHint),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppPaths.proPresenterTest),
              ),
            ],
          ),
        ]),
      ],
    };

    // The song display preview fills the rest of the page (#1040).
    final fill = category == SettingsCategory.songDisplay
        ? const SongDisplayPreviewSection()
        : null;
    final list = [
      if (showTitle)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  category.title(l10n),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (category.docs case final docs?)
                DocsHelpButton(
                  key: const Key('settings-category-docs'),
                  page: docs,
                  topic: category.title(l10n),
                ),
            ],
          ),
        ),
      if (category.scope case final scope?) SettingsScopeNote(scope),
      ...children,
    ];
    const bottom = 32.0;
    return SettingsOptionScroller(
      option: option,
      builder: (controller) => CustomScrollView(
        controller: controller,
        slivers: [
          SliverList.list(children: list),
          if (fill == null)
            const SliverToBoxAdapter(child: SizedBox(height: bottom))
          else
            SliverLayoutBuilder(
              builder: (context, constraints) => SliverToBoxAdapter(
                child: SizedBox(
                  height: math.max(
                    SongDisplayPreviewSection.minHeight,
                    constraints.viewportMainAxisExtent -
                        constraints.precedingScrollExtent,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: bottom),
                    child: fill,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// States at the top of the *Development* category that its features are
/// experimental (#559).
class _ExperimentalNote extends StatelessWidget {
  const _ExperimentalNote();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: const Key('settings-experimental-note'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: scheme.tertiaryContainer,
      child: ListTile(
        leading: Icon(
          Icons.science_outlined,
          color: scheme.onTertiaryContainer,
        ),
        title: Text(
          l10n.settingsDevelopmentNoteTitle,
          style: TextStyle(color: scheme.onTertiaryContainer),
        ),
        subtitle: Text(
          l10n.settingsDevelopmentNote,
          style: TextStyle(color: scheme.onTertiaryContainer),
        ),
      ),
    );
  }
}

/// Beat and click in live mode (ADR-0026), personal (ADR-0027): a section
/// of the musician settings. Edge flash and song map are offered for drums
/// only; the click's details only while it is on.
Widget _beatSection(
  AppLocalizations l10n,
  AppSettings s,
  SettingsNotifier notifier,
) => SettingsSection(
  key: const Key('settings-beat-section'),
  title: l10n.settingsBeatSection,
  hint: l10n.settingsBeatSectionHint,
  children: [
    SettingsSwitch(
      tileKey: const Key('settings-beat-display'),
      icon: Icons.av_timer,
      title: l10n.settingsBeatDisplay,
      hint: l10n.settingsBeatDisplayHint,
      value: s.showBeat,
      onChanged: (v) => notifier.update((s) => s.copyWith(beatDisplay: v)),
    ),
    if (s.showBeat)
      // Five choices do not fit a segmented button on a phone.
      SettingsDropdown(
        dropdownKey: const Key('settings-beat-subdivision'),
        icon: Icons.linear_scale,
        title: l10n.settingsBeatSubdivision,
        value: s.beatSubdivision,
        options: {
          BeatSubdivision.off: l10n.subdivisionOff,
          BeatSubdivision.asClick: l10n.beatSubdivisionAsClick,
          BeatSubdivision.eighths: l10n.subdivisionEighths,
          BeatSubdivision.sixteenths: l10n.subdivisionSixteenths,
          BeatSubdivision.triplets: l10n.subdivisionTriplets,
        },
        onChanged: (v) =>
            notifier.update((s) => s.copyWith(beatSubdivision: v)),
        hint: l10n.settingsBeatSubdivisionHint,
      ),
    if (s.showBeat && s.beatSubdivision != BeatSubdivision.off)
      SettingsChoice(
        tileKey: const Key('settings-beat-subdivision-style'),
        icon: Icons.adjust,
        title: l10n.settingsBeatSubdivisionStyle,
        value: s.beatSubdivisionStyle,
        options: {
          BeatSubdivisionStyle.dots: l10n.beatSubdivisionStyleDots,
          BeatSubdivisionStyle.rings: l10n.beatSubdivisionStyleRings,
          BeatSubdivisionStyle.pie: l10n.beatSubdivisionStylePie,
          BeatSubdivisionStyle.ball: l10n.beatSubdivisionStyleBall,
        },
        onChanged: (v) =>
            notifier.update((s) => s.copyWith(beatSubdivisionStyle: v)),
        hint: l10n.settingsBeatSubdivisionStyleHint,
      ),
    if (s.showBeat &&
        s.beatSubdivision != BeatSubdivision.off &&
        s.beatSubdivisionStyle == BeatSubdivisionStyle.pie)
      SettingsSwitch(
        tileKey: const Key('settings-beat-pie-flowing'),
        icon: Icons.timelapse,
        title: l10n.settingsBeatPieFlowing,
        hint: l10n.settingsBeatPieFlowingHint,
        value: s.beatPieFlowing,
        onChanged: (v) => notifier.update((s) => s.copyWith(beatPieFlowing: v)),
      ),
    if (s.isDrums)
      SettingsSwitch(
        tileKey: const Key('settings-edge-flash'),
        icon: Icons.flash_on_outlined,
        title: l10n.settingsEdgeFlash,
        hint: l10n.settingsEdgeFlashHint,
        value: s.showEdgeFlash,
        onChanged: (v) => notifier.update((s) => s.copyWith(edgeFlash: v)),
      ),
    SettingsSwitch(
      tileKey: const Key('settings-click'),
      icon: Icons.graphic_eq,
      title: l10n.settingsClick,
      hint: l10n.settingsClickHint,
      value: s.playClick,
      onChanged: (v) => notifier.update((s) => s.copyWith(click: v)),
    ),
    if (s.beatEnabled) ...[
      SettingsChoice(
        icon: Icons.play_arrow_outlined,
        title: l10n.settingsClickStart,
        value: s.beatStart,
        options: {
          ClickStart.automatic: l10n.clickStartAutomatic,
          ClickStart.manual: l10n.clickStartManual,
        },
        onChanged: (v) => notifier.update((s) => s.copyWith(clickStart: v)),
        hint: l10n.settingsClickStartHint,
      ),
      SettingsChoice(
        icon: Icons.exposure_plus_1,
        title: l10n.settingsCountIn,
        value: s.countInBars,
        options: {
          0: l10n.countInOff,
          1: l10n.countInOneBar,
          2: l10n.countInTwoBars,
        },
        onChanged: (v) => notifier.update((s) => s.copyWith(countInBars: v)),
      ),
      SettingsChoice(
        icon: Icons.hourglass_bottom,
        title: l10n.settingsClickDuration,
        value: s.clickDuration,
        options: {
          ClickDuration.wholeSong: l10n.clickDurationSong,
          ClickDuration.countIn: l10n.clickDurationCountIn,
        },
        onChanged: (v) => notifier.update((s) => s.copyWith(clickDuration: v)),
      ),
      SettingsChoice(
        icon: Icons.layers_outlined,
        title: l10n.settingsClickInBackground,
        value: s.clickInBackground,
        options: {
          ClickInBackground.stop: l10n.clickInBackgroundStop,
          ClickInBackground.keepPlaying: l10n.clickInBackgroundKeepPlaying,
        },
        onChanged: (v) =>
            notifier.update((s) => s.copyWith(clickInBackground: v)),
        hint: l10n.settingsClickInBackgroundHint,
      ),
    ],
    if (s.playClick) ...[
      SettingsChoice(
        icon: Icons.surround_sound_outlined,
        title: l10n.settingsClickSound,
        value: s.clickSound,
        options: {
          ClickSound.click: l10n.clickSoundClick,
          ClickSound.woodblock: l10n.clickSoundWoodblock,
          ClickSound.beep: l10n.clickSoundBeep,
        },
        onChanged: (v) => notifier.update((s) => s.copyWith(clickSound: v)),
      ),
      SettingsSwitch(
        icon: Icons.looks_one_outlined,
        title: l10n.settingsClickAccent,
        value: s.clickAccent,
        onChanged: (v) => notifier.update((s) => s.copyWith(clickAccent: v)),
        hint: l10n.settingsClickAccentHint,
      ),
      SettingsChoice(
        icon: Icons.more_horiz,
        title: l10n.settingsClickSubdivision,
        value: s.clickSubdivision,
        options: {
          for (final v in Subdivision.values) v: subdivisionLabel(l10n, v),
        },
        onChanged: (v) =>
            notifier.update((s) => s.copyWith(clickSubdivision: v)),
        hint: l10n.settingsClickSubdivisionHint,
      ),
    ],
    if (s.isDrums)
      SettingsSwitch(
        tileKey: const Key('settings-song-map'),
        icon: Icons.map_outlined,
        title: l10n.settingsSongMap,
        hint: l10n.settingsSongMapHint,
        value: s.showSongMap,
        onChanged: (v) => notifier.update((s) => s.copyWith(songMap: v)),
      ),
  ],
);

/// The click on this device (ADR-0026, ADR-0027): volume and the delay of
/// the audio output, which depend on the device and its headphones.
Widget _clickDeviceSection(
  AppLocalizations l10n,
  AppSettings s,
  SettingsNotifier notifier,
) => SettingsSection(
  title: l10n.settingsHeadingClick,
  children: [
    ListTile(
      key: const Key('settings-click-volume'),
      leading: const Icon(Icons.volume_up_outlined),
      title: Text(l10n.settingsClickVolume),
      subtitle: Slider(
        value: s.clickVolume,
        max: AppSettings.maxClickVolume,
        divisions: 40,
        onChanged: (v) => notifier.update((s) => s.copyWith(clickVolume: v)),
      ),
      trailing: Text('${(s.clickVolume * 100).round()} %'),
    ),
    ListTile(
      key: const Key('settings-audio-latency'),
      leading: const Icon(Icons.speed),
      title: Text(l10n.settingsAudioLatency),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(l10n.settingsAudioLatencyHint),
          ),
          Slider(
            value: s.audioLatencyMs.toDouble(),
            max: AppSettings.maxAudioLatencyMs.toDouble(),
            divisions: AppSettings.maxAudioLatencyMs ~/ 10,
            onChanged: (v) =>
                notifier.update((s) => s.copyWith(audioLatencyMs: v.round())),
          ),
        ],
      ),
      trailing: Text(l10n.audioLatencyValue(s.audioLatencyMs)),
    ),
    Builder(
      builder: (context) => ListTile(
        key: const Key('settings-audio-latency-measure'),
        leading: const Icon(Icons.headphones_outlined),
        title: Text(l10n.audioLatencyCalibrate),
        onTap: () async {
          final ms = await showLatencyCalibration(context);
          if (ms != null) {
            await notifier.update((s) => s.copyWith(audioLatencyMs: ms));
          }
        },
      ),
    ),
  ],
);
