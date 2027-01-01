// Every setting survives copyWith and the stored JSON (#2048). A setting is
// written by hand in about nine places; one forgotten in the decoder went
// unnoticed, as the round trips mostly used defaults.
library;

import 'dart:convert';
import 'dart:io';

import 'package:chordpro/chordpro.dart'
    show ChordNotation, ChordStyle, ChordView, NumeralSpelling, Subdivision;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:setding/audio/tuner.dart';
import 'package:setding/data/database.dart' show NoteSpace, VerseChords;
import 'package:setding/projection/projection_state.dart';
import 'package:setding/settings/settings.dart';

typedef _Case = ({
  /// A valid value that is not the default.
  Object value,
  AppSettings Function(AppSettings s, Object v) set,
  Object? Function(AppSettings s) get,
});

final _cases = <String, _Case>{
  'language': (
    value: LanguageMode.values.last,
    set: (s, v) => s.copyWith(language: v as LanguageMode),
    get: (s) => s.language,
  ),
  'notation': (
    value: ChordNotation.values.last,
    set: (s, v) => s.copyWith(notation: v as ChordNotation),
    get: (s) => s.notation,
  ),
  'chordView': (
    value: ChordView.values.last,
    set: (s, v) => s.copyWith(chordView: v as ChordView),
    get: (s) => s.chordView,
  ),
  'numeralSpelling': (
    value: NumeralSpelling.values.last,
    set: (s, v) => s.copyWith(numeralSpelling: v as NumeralSpelling),
    get: (s) => s.numeralSpelling,
  ),
  'nameFormat': (
    value: NameFormat.values.last,
    set: (s, v) => s.copyWith(nameFormat: v as NameFormat),
    get: (s) => s.nameFormat,
  ),
  'chordStyle': (
    value: ChordStyle.values.last,
    set: (s, v) => s.copyWith(chordStyle: v as ChordStyle),
    get: (s) => s.chordStyle,
  ),
  'chordSuperscript': (
    value: true,
    set: (s, v) => s.copyWith(chordSuperscript: v as bool),
    get: (s) => s.chordSuperscript,
  ),
  'displayMode': (
    value: DisplayMode.values.last,
    set: (s, v) => s.copyWith(displayMode: v as DisplayMode),
    get: (s) => s.displayMode,
  ),
  'themeMode': (
    value: ThemeMode.values.last,
    set: (s, v) => s.copyWith(themeMode: v as ThemeMode),
    get: (s) => s.themeMode,
  ),
  'accent': (
    value: AccentColor.values.last,
    set: (s, v) => s.copyWith(accent: v as AccentColor),
    get: (s) => s.accent,
  ),
  'firstDayOfWeek': (
    value: FirstDayOfWeek.values.last,
    set: (s, v) => s.copyWith(firstDayOfWeek: v as FirstDayOfWeek),
    get: (s) => s.firstDayOfWeek,
  ),
  'columns': (
    value: ColumnMode.values.last,
    set: (s, v) => s.copyWith(columns: v as ColumnMode),
    get: (s) => s.columns,
  ),
  'pageTurn': (
    value: PageTurnMode.values.last,
    set: (s, v) => s.copyWith(pageTurn: v as PageTurnMode),
    get: (s) => s.pageTurn,
  ),
  'liveAppearance': (
    value: LiveAppearance.values.last,
    set: (s, v) => s.copyWith(liveAppearance: v as LiveAppearance),
    get: (s) => s.liveAppearance,
  ),
  'autoFit': (
    value: false,
    set: (s, v) => s.copyWith(autoFit: v as bool),
    get: (s) => s.autoFit,
  ),
  'noteSpace': (
    value: NoteSpace.values.last,
    set: (s, v) => s.copyWith(noteSpace: v as NoteSpace),
    get: (s) => s.noteSpace,
  ),
  'verseChords': (
    value: VerseChords.values.last,
    set: (s, v) => s.copyWith(verseChords: v as VerseChords),
    get: (s) => s.verseChords,
  ),
  'stackedChoruses': (
    value: true,
    set: (s, v) => s.copyWith(stackedChoruses: v as bool),
    get: (s) => s.stackedChoruses,
  ),
  'setProgress': (
    value: false,
    set: (s, v) => s.copyWith(setProgress: v as bool),
    get: (s) => s.setProgress,
  ),
  'liveQuickButton': (
    value: false,
    set: (s, v) => s.copyWith(liveQuickButton: v as bool),
    get: (s) => s.liveQuickButton,
  ),
  'liveQuickActions': (
    value: const [LiveQuickAction.key, LiveQuickAction.beat],
    set: (s, v) => s.copyWith(liveQuickActions: v as List<LiveQuickAction>),
    get: (s) => s.liveQuickActions,
  ),
  'liveQuickButtonLeft': (
    value: true,
    set: (s, v) => s.copyWith(liveQuickButtonLeft: v as bool),
    get: (s) => s.liveQuickButtonLeft,
  ),
  'liveQuickLabels': (
    value: true,
    set: (s, v) => s.copyWith(liveQuickLabels: v as bool),
    get: (s) => s.liveQuickLabels,
  ),
  'chorusRepeat': (
    value: ChorusRepeat.values.last,
    set: (s, v) => s.copyWith(chorusRepeat: v as ChorusRepeat),
    get: (s) => s.chorusRepeat,
  ),
  'fontSize': (
    value: 26.0,
    set: (s, v) => s.copyWith(fontSize: v as double),
    get: (s) => s.fontSize,
  ),
  'instrument': (
    value: 'my instrument',
    set: (s, v) => s.copyWith(instrument: v as String),
    get: (s) => s.instrument,
  ),
  'bassStrings': (
    value: 5,
    set: (s, v) => s.copyWith(bassStrings: v as int),
    get: (s) => s.bassStrings,
  ),
  'tunerReferencePitch': (
    value: 442,
    set: (s, v) => s.copyWith(tunerReferencePitch: v as int),
    get: (s) => s.tunerReferencePitch,
  ),
  'tunerTuning': (
    value: 'my tunerTuning',
    set: (s, v) => s.copyWith(tunerTuning: v as String),
    get: (s) => s.tunerTuning,
  ),
  'customTunings': (
    value: const [
      Tuning(id: 'custom-1', strings: [40, 45, 50], name: 'Mine'),
    ],
    set: (s, v) => s.copyWith(customTunings: v as List<Tuning>),
    get: (s) => s.customTunings,
  ),
  'violinChords': (
    value: ViolinChords.values.last,
    set: (s, v) => s.copyWith(violinChords: v as ViolinChords),
    get: (s) => s.violinChords,
  ),
  'userName': (
    value: 'my userName',
    set: (s, v) => s.copyWith(userName: v as String),
    get: (s) => s.userName,
  ),
  'diagrams': (
    value: DiagramsPosition.values.last,
    set: (s, v) => s.copyWith(diagrams: v as DiagramsPosition),
    get: (s) => s.diagrams,
  ),
  'chordTones': (
    value: true,
    set: (s, v) => s.copyWith(chordTones: v as bool),
    get: (s) => s.chordTones,
  ),
  'serverUrl': (
    value: 'my serverUrl',
    set: (s, v) => s.copyWith(serverUrl: v as String),
    get: (s) => s.serverUrl,
  ),
  'syncMode': (
    value: SyncMode.values.last,
    set: (s, v) => s.copyWith(syncMode: v as SyncMode),
    get: (s) => s.syncMode,
  ),
  'beatDisplay': (
    value: true,
    set: (s, v) => s.copyWith(beatDisplay: v as bool),
    get: (s) => s.beatDisplay,
  ),
  'edgeFlash': (
    value: true,
    set: (s, v) => s.copyWith(edgeFlash: v as bool),
    get: (s) => s.edgeFlash,
  ),
  'click': (
    value: true,
    set: (s, v) => s.copyWith(click: v as bool),
    get: (s) => s.click,
  ),
  'clickStart': (
    value: ClickStart.values.last,
    set: (s, v) => s.copyWith(clickStart: v as ClickStart),
    get: (s) => s.clickStart,
  ),
  'clickDuration': (
    value: ClickDuration.values.last,
    set: (s, v) => s.copyWith(clickDuration: v as ClickDuration),
    get: (s) => s.clickDuration,
  ),
  'clickInBackground': (
    value: ClickInBackground.values.last,
    set: (s, v) => s.copyWith(clickInBackground: v as ClickInBackground),
    get: (s) => s.clickInBackground,
  ),
  'countInBars': (
    value: 1,
    set: (s, v) => s.copyWith(countInBars: v as int),
    get: (s) => s.countInBars,
  ),
  'clickVolume': (
    value: 1.5,
    set: (s, v) => s.copyWith(clickVolume: v as double),
    get: (s) => s.clickVolume,
  ),
  'clickAccent': (
    value: false,
    set: (s, v) => s.copyWith(clickAccent: v as bool),
    get: (s) => s.clickAccent,
  ),
  'clickSound': (
    value: ClickSound.values.last,
    set: (s, v) => s.copyWith(clickSound: v as ClickSound),
    get: (s) => s.clickSound,
  ),
  'pitchClick': (
    value: -5,
    set: (s, v) => s.copyWith(pitchClick: v as int),
    get: (s) => s.pitchClick,
  ),
  'pitchWoodblock': (
    value: 4,
    set: (s, v) => s.copyWith(pitchWoodblock: v as int),
    get: (s) => s.pitchWoodblock,
  ),
  'pitchBeep': (
    value: 12,
    set: (s, v) => s.copyWith(pitchBeep: v as int),
    get: (s) => s.pitchBeep,
  ),
  'clickSubdivision': (
    value: Subdivision.values.last,
    set: (s, v) => s.copyWith(clickSubdivision: v as Subdivision),
    get: (s) => s.clickSubdivision,
  ),
  'beatSubdivision': (
    value: BeatSubdivision.values.last,
    set: (s, v) => s.copyWith(beatSubdivision: v as BeatSubdivision),
    get: (s) => s.beatSubdivision,
  ),
  'beatSubdivisionStyle': (
    value: BeatSubdivisionStyle.values.last,
    set: (s, v) => s.copyWith(beatSubdivisionStyle: v as BeatSubdivisionStyle),
    get: (s) => s.beatSubdivisionStyle,
  ),
  'beatPieFlowing': (
    value: true,
    set: (s, v) => s.copyWith(beatPieFlowing: v as bool),
    get: (s) => s.beatPieFlowing,
  ),
  'audioLatencyMs': (
    value: 120,
    set: (s, v) => s.copyWith(audioLatencyMs: v as int),
    get: (s) => s.audioLatencyMs,
  ),
  'songMap': (
    value: true,
    set: (s, v) => s.copyWith(songMap: v as bool),
    get: (s) => s.songMap,
  ),
  'showAnnotations': (
    value: false,
    set: (s, v) => s.copyWith(showAnnotations: v as bool),
    get: (s) => s.showAnnotations,
  ),
  'showOutsideSequence': (
    value: false,
    set: (s, v) => s.copyWith(showOutsideSequence: v as bool),
    get: (s) => s.showOutsideSequence,
  ),
  'repeatedChorusOnce': (
    value: true,
    set: (s, v) => s.copyWith(repeatedChorusOnce: v as bool),
    get: (s) => s.repeatedChorusOnce,
  ),
  'annotationFinger': (
    value: false,
    set: (s, v) => s.copyWith(annotationFinger: v as bool),
    get: (s) => s.annotationFinger,
  ),
  'spaceStartsBeat': (
    value: true,
    set: (s, v) => s.copyWith(spaceStartsBeat: v as bool),
    get: (s) => s.spaceStartsBeat,
  ),
  'liveClock': (
    value: true,
    set: (s, v) => s.copyWith(liveClock: v as bool),
    get: (s) => s.liveClock,
  ),
  'liveClockFormat': (
    value: ClockFormat.values.last,
    set: (s, v) => s.copyWith(liveClockFormat: v as ClockFormat),
    get: (s) => s.liveClockFormat,
  ),
  'liveElapsed': (
    value: true,
    set: (s, v) => s.copyWith(liveElapsed: v as bool),
    get: (s) => s.liveElapsed,
  ),
  'liveBattery': (
    value: true,
    set: (s, v) => s.copyWith(liveBattery: v as bool),
    get: (s) => s.liveBattery,
  ),
  'drumPanelView': (
    value: DrumPanelView.values.last,
    set: (s, v) => s.copyWith(drumPanelView: v as DrumPanelView),
    get: (s) => s.drumPanelView,
  ),
  'drumFontScale': (
    value: 1.3,
    set: (s, v) => s.copyWith(drumFontScale: v as double),
    get: (s) => s.drumFontScale,
  ),
  'songDisplay': (
    value: const SongDisplay.preset(SongDisplayPreset.chorusFocus),
    set: (s, v) => s.copyWith(songDisplay: v as SongDisplay),
    get: (s) => s.songDisplay,
  ),
  'editorTypingAids': (
    value: false,
    set: (s, v) => s.copyWith(editorTypingAids: v as bool),
    get: (s) => s.editorTypingAids,
  ),
  'editorCommandRow': (
    value: false,
    set: (s, v) => s.copyWith(editorCommandRow: v as bool),
    get: (s) => s.editorCommandRow,
  ),
  'editorFontSize': (
    value: 18.0,
    set: (s, v) => s.copyWith(editorFontSize: v as double),
    get: (s) => s.editorFontSize,
  ),
  'developerMode': (
    value: true,
    set: (s, v) => s.copyWith(developerMode: v as bool),
    get: (s) => s.developerMode,
  ),
  'midiEnabled': (
    value: true,
    set: (s, v) => s.copyWith(midiEnabled: v as bool),
    get: (s) => s.midiEnabled,
  ),
  'showLocalLibrary': (
    value: false,
    set: (s, v) => s.copyWith(showLocalLibrary: v as bool),
    get: (s) => s.showLocalLibrary,
  ),
  'openAfterImport': (
    value: false,
    set: (s, v) => s.copyWith(openAfterImport: v as bool),
    get: (s) => s.openAfterImport,
  ),
  'proPresenterPlaylistName': (
    value: 'my proPresenterPlaylistName',
    set: (s, v) => s.copyWith(proPresenterPlaylistName: v as String),
    get: (s) => s.proPresenterPlaylistName,
  ),
  'proPresenterEnabled': (
    value: true,
    set: (s, v) => s.copyWith(proPresenterEnabled: v as bool),
    get: (s) => s.proPresenterEnabled,
  ),
  'proPresenterAddress': (
    value: 'my proPresenterAddress',
    set: (s, v) => s.copyWith(proPresenterAddress: v as String),
    get: (s) => s.proPresenterAddress,
  ),
  'midiOutputName': (
    value: 'my midiOutputName',
    set: (s, v) => s.copyWith(midiOutputName: v as String),
    get: (s) => s.midiOutputName,
  ),
  'midiProfile': (
    value: MidiProfileKind.values.last,
    set: (s, v) => s.copyWith(midiProfile: v as MidiProfileKind),
    get: (s) => s.midiProfile,
  ),
  'midiChannel': (
    value: 7,
    set: (s, v) => s.copyWith(midiChannel: v as int),
    get: (s) => s.midiChannel,
  ),
  'midiPreview': (
    value: true,
    set: (s, v) => s.copyWith(midiPreview: v as bool),
    get: (s) => s.midiPreview,
  ),
  'midiTakeOver': (
    value: true,
    set: (s, v) => s.copyWith(midiTakeOver: v as bool),
    get: (s) => s.midiTakeOver,
  ),
  'projectionEnabled': (
    value: true,
    set: (s, v) => s.copyWith(projectionEnabled: v as bool),
    get: (s) => s.projectionEnabled,
  ),
  'projectionTheme': (
    value: ProjectionTheme.values.last,
    set: (s, v) => s.copyWith(projectionTheme: v as ProjectionTheme),
    get: (s) => s.projectionTheme,
  ),
  'projectionFont': (
    value: ProjectionFont.values.last,
    set: (s, v) => s.copyWith(projectionFont: v as ProjectionFont),
    get: (s) => s.projectionFont,
  ),
  'projectionAlign': (
    value: ProjectionAlign.values.last,
    set: (s, v) => s.copyWith(projectionAlign: v as ProjectionAlign),
    get: (s) => s.projectionAlign,
  ),
  'projectionLines': (
    value: 4,
    set: (s, v) => s.copyWith(projectionLines: v as int),
    get: (s) => s.projectionLines,
  ),
  'projectionCopyright': (
    value: ProjectionCopyright.values.last,
    set: (s, v) => s.copyWith(projectionCopyright: v as ProjectionCopyright),
    get: (s) => s.projectionCopyright,
  ),
  'projectionMarkersAsText': (
    value: true,
    set: (s, v) => s.copyWith(projectionMarkersAsText: v as bool),
    get: (s) => s.projectionMarkersAsText,
  ),
  'projectionSecondLanguage': (
    value: 'my projectionSecondLanguage',
    set: (s, v) => s.copyWith(projectionSecondLanguage: v as String),
    get: (s) => s.projectionSecondLanguage,
  ),
  'projectionPreview': (
    value: true,
    set: (s, v) => s.copyWith(projectionPreview: v as bool),
    get: (s) => s.projectionPreview,
  ),
  'projectionTurnsSlides': (
    value: true,
    set: (s, v) => s.copyWith(projectionTurnsSlides: v as bool),
    get: (s) => s.projectionTurnsSlides,
  ),
  'projectionShowLabel': (
    value: false,
    set: (s, v) => s.copyWith(projectionShowLabel: v as bool),
    get: (s) => s.projectionShowLabel,
  ),
};

Map<String, Object?> _values(AppSettings s) => {
  for (final MapEntry(:key, :value) in _cases.entries) key: value.get(s),
};

AppSettings _stored(AppSettings s) => AppSettings.fromJson(
  jsonDecode(jsonEncode(s.toJson())) as Map<String, Object?>,
);

void main() {
  const defaults = AppSettings();

  test('every setting has a value here that is not its default', () {
    final source = File('lib/settings/settings.dart').readAsStringSync();
    final start = source.indexOf('const AppSettings({');
    final constructor = source.substring(start, source.indexOf('});', start));
    final fields = {
      for (final m in RegExp(r'this\.(\w+)').allMatches(constructor)) m[1]!,
    };
    expect(fields.length, greaterThan(80));
    expect(
      _cases.keys.toSet(),
      fields,
      reason: 'a new setting needs an entry in _cases',
    );
    for (final MapEntry(:key, :value) in _cases.entries) {
      expect(value.get(defaults), isNot(value.value), reason: key);
    }
  });

  for (final MapEntry(:key, value: setting) in _cases.entries) {
    test('$key: copyWith sets and keeps it, the stored JSON holds it', () {
      // Only this setting differs, so one that is mixed up with another
      // fails as well.
      final expected = {..._values(defaults), key: setting.value};
      final changed = setting.set(defaults, setting.value);
      expect(_values(changed), expected);
      expect(_values(changed.copyWith()), expected);
      expect(_values(_stored(changed)), expected);
    });
  }

  test('all settings together survive copyWith and the stored JSON', () {
    final all = _cases.values.fold(defaults, (s, c) => c.set(s, c.value));
    final expected = {
      for (final MapEntry(:key, :value) in _cases.entries) key: value.value,
    };
    expect(_values(all.copyWith()), expected);
    expect(_values(_stored(all)), expected);
  });
}
