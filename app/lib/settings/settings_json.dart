import 'dart:convert';

import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/tuner.dart' show Tuning;
import '../data/database.dart' show NoteSpace, VerseChords, chordViewOf;
import '../projection/projection_state.dart';
import 'settings.dart';

/// The stored name of [Subdivision.off] as the click's setting (#1966).
const _mainBeatsOnly = 'mainBeats';

/// Which settings follow the person (synced with the account) and which
/// stay on the device (ADR-0027): [AppSettings.scopes]. Every key of
/// [encodeSettings] has a scope; a test checks that a new setting gets one.
const settingSyncScopes = <String, SettingSyncScope>{
  'language': SettingSyncScope.personal,
  'notation': SettingSyncScope.personal,
  'chordView': SettingSyncScope.personal,
  // Written for older app versions, which only know Nashville numbers.
  'nashville': SettingSyncScope.personal,
  'numeralSpelling': SettingSyncScope.personal,
  'nameFormat': SettingSyncScope.personal,
  'chordStyle': SettingSyncScope.personal,
  'chordSuperscript': SettingSyncScope.personal,
  'displayMode': SettingSyncScope.personal,
  'themeMode': SettingSyncScope.personal,
  'accent': SettingSyncScope.personal,
  // How the person reads a calendar (#1837).
  'firstDayOfWeek': SettingSyncScope.personal,
  'setProgress': SettingSyncScope.personal,
  // The quick button of live mode (#2097): a habit of the person.
  'liveQuickButton': SettingSyncScope.personal,
  'liveQuickActions': SettingSyncScope.personal,
  'liveQuickButtonLeft': SettingSyncScope.personal,
  'liveQuickLabels': SettingSyncScope.personal,
  'chorusRepeat': SettingSyncScope.personal,
  'instrument': SettingSyncScope.personal,
  'bassStrings': SettingSyncScope.personal,
  'tunerReferencePitch': SettingSyncScope.personal,
  // The tuner's last tuning and the user's own tunings (ADR-0085).
  'tunerTuning': SettingSyncScope.personal,
  'customTunings': SettingSyncScope.personal,
  'violinChords': SettingSyncScope.personal,
  'userName': SettingSyncScope.personal,
  'diagrams': SettingSyncScope.personal,
  'chordTones': SettingSyncScope.personal,
  // Space for notes in live mode of songs without an own choice
  // (ADR-0082): synced, like the choice of a song.
  'noteSpace': SettingSyncScope.personal,
  'columns': SettingSyncScope.device,
  'pageTurn': SettingSyncScope.device,
  'liveAppearance': SettingSyncScope.device,
  'autoFit': SettingSyncScope.device,
  // Verses and choruses of songs without an own choice (#1493): what fits
  // depends on the screen, like the columns.
  'verseChords': SettingSyncScope.device,
  'stackedChoruses': SettingSyncScope.device,
  'fontSize': SettingSyncScope.device,
  'serverUrl': SettingSyncScope.device,
  'syncMode': SettingSyncScope.device,
  // Beat and click (ADR-0026): how the person likes to play; the volume
  // and the audio delay depend on the device and its headphones.
  'beatDisplay': SettingSyncScope.personal,
  'edgeFlash': SettingSyncScope.personal,
  'click': SettingSyncScope.personal,
  'clickStart': SettingSyncScope.personal,
  'clickDuration': SettingSyncScope.personal,
  'clickInBackground': SettingSyncScope.personal,
  'countInBars': SettingSyncScope.personal,
  'clickAccent': SettingSyncScope.personal,
  'clickSound': SettingSyncScope.personal,
  'pitchClick': SettingSyncScope.personal,
  'pitchWoodblock': SettingSyncScope.personal,
  'pitchBeep': SettingSyncScope.personal,
  'clickSubdivision': SettingSyncScope.personal,
  'beatSubdivision': SettingSyncScope.personal,
  'beatSubdivisionStyle': SettingSyncScope.personal,
  'beatPieFlowing': SettingSyncScope.personal,
  'songMap': SettingSyncScope.personal,
  'clickVolume': SettingSyncScope.device,
  'audioLatencyMs': SettingSyncScope.device,
  // Freehand annotations (ADR-0032): whether to see them follows the
  // person; drawing with a finger depends on the device having a stylus.
  'showAnnotations': SettingSyncScope.personal,
  'annotationFinger': SettingSyncScope.device,
  // Space for the beat (#969): depends on the keyboard of the device.
  'spaceStartsBeat': SettingSyncScope.device,
  // Time of day and playing time in live mode (#1505): part of the live
  // appearance of the screen.
  'liveClock': SettingSyncScope.device,
  'liveClockFormat': SettingSyncScope.device,
  'liveElapsed': SettingSyncScope.device,
  // Battery level in live mode (#1515): not every device has a battery.
  'liveBattery': SettingSyncScope.device,
  // Set or song map on a phone in drummer mode (#952).
  'drumPanelView': SettingSyncScope.device,
  // Font of the drummer view (#1757): depends on the screen.
  'drumFontScale': SettingSyncScope.device,
  // Parts outside the sequence (ADR-0007): a reading habit of the person.
  'showOutsideSequence': SettingSyncScope.personal,
  // Written-out repeated choruses (#955): a reading habit of the person.
  'repeatedChorusOnce': SettingSyncScope.personal,
  // Song display styles (ADR-0033): a reading habit of the person.
  'songDisplay': SettingSyncScope.personal,
  'editorTypingAids': SettingSyncScope.personal,
  // Second toolbar row (#1973): depends on the screen and on the mouse.
  'editorCommandRow': SettingSyncScope.device,
  'editorFontSize': SettingSyncScope.device,
  // Developer mode (#559): a choice of the person, on every device.
  'developerMode': SettingSyncScope.personal,
  // MIDI (ADR-0039): the keyboard on the stage is connected to this
  // device.
  'midiEnabled': SettingSyncScope.device,
  // The local library is on this device only (ADR-0054).
  'showLocalLibrary': SettingSyncScope.device,
  // Opening a song after the import (#1027): a habit of the person.
  'openAfterImport': SettingSyncScope.personal,
  // How the person names playlists in ProPresenter (ADR-0086, #1858).
  'proPresenterPlaylistName': SettingSyncScope.personal,
  // The ProPresenter of the place, in its local network (ADR-0086).
  'proPresenterEnabled': SettingSyncScope.device,
  'proPresenterAddress': SettingSyncScope.device,
  'midiOutputName': SettingSyncScope.device,
  'midiProfile': SettingSyncScope.device,
  'midiChannel': SettingSyncScope.device,
  'midiPreview': SettingSyncScope.device,
  'midiTakeOver': SettingSyncScope.device,
  // The lyrics projection (ADR-0068): the projector of the place.
  'projectionEnabled': SettingSyncScope.device,
  'projectionTheme': SettingSyncScope.device,
  'projectionFont': SettingSyncScope.device,
  'projectionAlign': SettingSyncScope.device,
  'projectionLines': SettingSyncScope.device,
  'projectionCopyright': SettingSyncScope.device,
  'projectionMarkersAsText': SettingSyncScope.device,
  'projectionSecondLanguage': SettingSyncScope.device,
  'projectionPreview': SettingSyncScope.device,
  'projectionTurnsSlides': SettingSyncScope.device,
  'projectionShowLabel': SettingSyncScope.device,
};

/// [AppSettings.toJson]: the settings as JSON values (enums by name), keyed
/// as stored.
Map<String, Object> encodeSettings(AppSettings s) => s._encode();

extension on AppSettings {
  Map<String, Object> _encode() => {
    'language': language.name,
    'notation': notation.name,
    'chordView': chordView.name,
    'nashville': chordView.isDegrees,
    'numeralSpelling': numeralSpelling.name,
    'nameFormat': nameFormat.name,
    'chordStyle': chordStyle.name,
    'chordSuperscript': chordSuperscript,
    'displayMode': displayMode.name,
    'themeMode': themeMode.name,
    'accent': accent.name,
    'firstDayOfWeek': firstDayOfWeek.name,
    'columns': columns.name,
    'pageTurn': pageTurn.name,
    'liveAppearance': liveAppearance.name,
    'autoFit': autoFit,
    'noteSpace': noteSpace.name,
    'verseChords': verseChords.name,
    'stackedChoruses': stackedChoruses,
    'setProgress': setProgress,
    'liveQuickButton': liveQuickButton,
    // The names in one text: the stored preferences hold no lists.
    'liveQuickActions': liveQuickActions.map((a) => a.name).join(','),
    'liveQuickButtonLeft': liveQuickButtonLeft,
    'liveQuickLabels': liveQuickLabels,
    'chorusRepeat': chorusRepeat.name,
    'instrument': instrument,
    'bassStrings': bassStrings,
    'tunerReferencePitch': tunerReferencePitch,
    'tunerTuning': tunerTuning,
    // A JSON text: the stored preferences hold no lists.
    'customTunings': jsonEncode([for (final t in customTunings) t.toJson()]),
    'violinChords': violinChords.name,
    'userName': userName,
    'diagrams': diagrams.name,
    // `this.`: the chordpro package has a function of this name.
    'chordTones': this.chordTones,
    'fontSize': fontSize,
    'serverUrl': serverUrl,
    'syncMode': syncMode.name,
    // Unset choices that follow the instrument are left out.
    'beatDisplay': ?beatDisplay,
    'edgeFlash': ?edgeFlash,
    'click': ?click,
    'clickStart': ?clickStart?.name,
    'clickDuration': clickDuration.name,
    'clickInBackground': clickInBackground.name,
    'countInBars': countInBars,
    'clickVolume': clickVolume,
    'clickAccent': clickAccent,
    'clickSound': clickSound.name,
    'pitchClick': pitchClick,
    'pitchWoodblock': pitchWoodblock,
    'pitchBeep': pitchBeep,
    // Not `off`, which means the standard since #1966 (see fromJson).
    'clickSubdivision': clickSubdivision == Subdivision.off
        ? _mainBeatsOnly
        : clickSubdivision.name,
    'beatSubdivision': beatSubdivision.name,
    'beatSubdivisionStyle': beatSubdivisionStyle.name,
    'beatPieFlowing': beatPieFlowing,
    'audioLatencyMs': audioLatencyMs,
    'songMap': ?this.songMap,
    'showAnnotations': showAnnotations,
    'showOutsideSequence': showOutsideSequence,
    'repeatedChorusOnce': repeatedChorusOnce,
    'annotationFinger': annotationFinger,
    'spaceStartsBeat': spaceStartsBeat,
    'liveClock': liveClock,
    'liveClockFormat': liveClockFormat.name,
    'liveElapsed': liveElapsed,
    'liveBattery': liveBattery,
    'drumPanelView': drumPanelView.name,
    'drumFontScale': drumFontScale,
    'songDisplay': songDisplay.toJsonString(),
    'editorTypingAids': editorTypingAids,
    'editorCommandRow': editorCommandRow,
    'editorFontSize': editorFontSize,
    'developerMode': developerMode,
    'midiEnabled': midiEnabled,
    'showLocalLibrary': showLocalLibrary,
    'openAfterImport': openAfterImport,
    'proPresenterPlaylistName': proPresenterPlaylistName,
    'proPresenterEnabled': proPresenterEnabled,
    'proPresenterAddress': proPresenterAddress,
    'midiOutputName': midiOutputName,
    'midiProfile': midiProfile.name,
    'midiChannel': midiChannel,
    'midiPreview': midiPreview,
    'midiTakeOver': midiTakeOver,
    'projectionEnabled': projectionEnabled,
    'projectionTheme': projectionTheme.name,
    'projectionFont': projectionFont.name,
    'projectionAlign': projectionAlign.name,
    'projectionLines': projectionLines,
    'projectionCopyright': projectionCopyright.name,
    'projectionMarkersAsText': projectionMarkersAsText,
    'projectionSecondLanguage': projectionSecondLanguage,
    'projectionPreview': projectionPreview,
    'projectionTurnsSlides': projectionTurnsSlides,
    'projectionShowLabel': projectionShowLabel,
  };
}

/// [AppSettings.fromJson]: settings from JSON values; a missing key, a value
/// of the wrong type or an unknown value (e.g. from a newer app version) gives
/// the default.
AppSettings decodeSettings(Map<String, Object?> json) {
  T pick<T extends Enum>(List<T> values, String key, T fallback) {
    final name = json[key];
    return values.firstWhere((v) => v.name == name, orElse: () => fallback);
  }

  bool flag(String key, bool fallback) => switch (json[key]) {
    final bool b => b,
    _ => fallback,
  };
  String text(String key, String fallback) => switch (json[key]) {
    final String v => v,
    _ => fallback,
  };
  bool? maybe(String key) => switch (json[key]) {
    final bool b => b,
    _ => null,
  };
  T? pickOrNull<T extends Enum>(List<T> values, String key) {
    for (final v in values) {
      if (v.name == json[key]) return v;
    }
    return null;
  }

  num? number(String key) => switch (json[key]) {
    final num v => v,
    _ => null,
  };

  int pitch(String key, int fallback) => (number(key)?.round() ?? fallback)
      .clamp(-AppSettings.maxClickPitch, AppSettings.maxClickPitch);

  const d = AppSettings();
  return AppSettings(
    language: pick(LanguageMode.values, 'language', d.language),
    notation: pick(ChordNotation.values, 'notation', d.notation),
    chordView: chordViewOf(json['chordView'], json['nashville']) ?? d.chordView,
    numeralSpelling: pick(
      NumeralSpelling.values,
      'numeralSpelling',
      d.numeralSpelling,
    ),
    nameFormat: pick(NameFormat.values, 'nameFormat', d.nameFormat),
    chordStyle: pick(ChordStyle.values, 'chordStyle', d.chordStyle),
    chordSuperscript: flag('chordSuperscript', d.chordSuperscript),
    displayMode: pick(DisplayMode.values, 'displayMode', d.displayMode),
    themeMode: pick(ThemeMode.values, 'themeMode', d.themeMode),
    accent: pick(AccentColor.values, 'accent', d.accent),
    firstDayOfWeek: pick(
      FirstDayOfWeek.values,
      'firstDayOfWeek',
      d.firstDayOfWeek,
    ),
    columns: pick(ColumnMode.values, 'columns', d.columns),
    pageTurn: pick(PageTurnMode.values, 'pageTurn', d.pageTurn),
    liveAppearance: pick(
      LiveAppearance.values,
      'liveAppearance',
      d.liveAppearance,
    ),
    autoFit: flag('autoFit', d.autoFit),
    noteSpace: pick(NoteSpace.values, 'noteSpace', d.noteSpace),
    verseChords: pick(VerseChords.values, 'verseChords', d.verseChords),
    stackedChoruses: flag('stackedChoruses', d.stackedChoruses),
    setProgress: flag('setProgress', d.setProgress),
    liveQuickButton: flag('liveQuickButton', d.liveQuickButton),
    liveQuickActions: _liveQuickActions(json['liveQuickActions']),
    liveQuickButtonLeft: flag('liveQuickButtonLeft', d.liveQuickButtonLeft),
    liveQuickLabels: flag('liveQuickLabels', d.liveQuickLabels),
    chorusRepeat: pick(ChorusRepeat.values, 'chorusRepeat', d.chorusRepeat),
    instrument: text('instrument', d.instrument),
    bassStrings: switch (json['bassStrings']) {
      final int v when AppSettings.bassStringCounts.contains(v) => v,
      _ => d.bassStrings,
    },
    tunerReferencePitch: switch (json['tunerReferencePitch']) {
      final int v
          when v >= AppSettings.minTunerReferencePitch &&
              v <= AppSettings.maxTunerReferencePitch =>
        v,
      _ => d.tunerReferencePitch,
    },
    tunerTuning: text('tunerTuning', d.tunerTuning),
    customTunings: _customTunings(json['customTunings']),
    violinChords: pick(ViolinChords.values, 'violinChords', d.violinChords),
    userName: text('userName', d.userName),
    diagrams: pick(DiagramsPosition.values, 'diagrams', d.diagrams),
    chordTones: flag('chordTones', d.chordTones),
    serverUrl: text('serverUrl', d.serverUrl),
    syncMode: pick(SyncMode.values, 'syncMode', d.syncMode),
    fontSize: switch (json['fontSize']) {
      final num v => v.toDouble().clamp(
        AppSettings.minFontSize,
        AppSettings.maxFontSize,
      ),
      _ => d.fontSize,
    },
    beatDisplay: maybe('beatDisplay'),
    edgeFlash: maybe('edgeFlash'),
    click: maybe('click'),
    clickStart: pickOrNull(ClickStart.values, 'clickStart'),
    clickDuration: pick(ClickDuration.values, 'clickDuration', d.clickDuration),
    clickInBackground: pick(
      ClickInBackground.values,
      'clickInBackground',
      d.clickInBackground,
    ),
    countInBars: (number('countInBars')?.toInt() ?? d.countInBars).clamp(0, 2),
    clickVolume: (number('clickVolume')?.toDouble() ?? d.clickVolume).clamp(
      0.0,
      AppSettings.maxClickVolume,
    ),
    clickAccent: flag('clickAccent', d.clickAccent),
    clickSound: pick(ClickSound.values, 'clickSound', d.clickSound),
    pitchClick: pitch('pitchClick', d.pitchClick),
    pitchWoodblock: pitch('pitchWoodblock', d.pitchWoodblock),
    pitchBeep: pitch('pitchBeep', d.pitchBeep),
    // A boolean before #698: on meant eighths. `off` was the default until
    // #1966 and was stored without being chosen, so it is the standard now.
    clickSubdivision: switch (json['clickSubdivision']) {
      true => Subdivision.eighths,
      false || 'off' => Subdivision.standard,
      _mainBeatsOnly => Subdivision.off,
      _ => pick(Subdivision.values, 'clickSubdivision', d.clickSubdivision),
    },
    beatSubdivision: pick(
      BeatSubdivision.values,
      'beatSubdivision',
      d.beatSubdivision,
    ),
    beatSubdivisionStyle: pick(
      BeatSubdivisionStyle.values,
      'beatSubdivisionStyle',
      d.beatSubdivisionStyle,
    ),
    beatPieFlowing: flag('beatPieFlowing', d.beatPieFlowing),
    audioLatencyMs: (number('audioLatencyMs')?.toInt() ?? d.audioLatencyMs)
        .clamp(0, AppSettings.maxAudioLatencyMs),
    songMap: maybe('songMap'),
    showAnnotations: flag('showAnnotations', d.showAnnotations),
    showOutsideSequence: flag('showOutsideSequence', d.showOutsideSequence),
    repeatedChorusOnce: flag('repeatedChorusOnce', d.repeatedChorusOnce),
    annotationFinger: flag('annotationFinger', d.annotationFinger),
    spaceStartsBeat: flag('spaceStartsBeat', d.spaceStartsBeat),
    liveClock: flag('liveClock', d.liveClock),
    liveClockFormat: pick(
      ClockFormat.values,
      'liveClockFormat',
      d.liveClockFormat,
    ),
    liveElapsed: flag('liveElapsed', d.liveElapsed),
    liveBattery: flag('liveBattery', d.liveBattery),
    drumPanelView: pick(DrumPanelView.values, 'drumPanelView', d.drumPanelView),
    drumFontScale: switch (json['drumFontScale']) {
      final num v => v.toDouble().clamp(
        AppSettings.minDrumFontScale,
        AppSettings.maxDrumFontScale,
      ),
      _ => d.drumFontScale,
    },
    editorTypingAids: flag('editorTypingAids', d.editorTypingAids),
    editorCommandRow: flag('editorCommandRow', d.editorCommandRow),
    editorFontSize: switch (json['editorFontSize']) {
      final num v => v.toDouble().clamp(
        AppSettings.minEditorFontSize,
        AppSettings.maxEditorFontSize,
      ),
      _ => d.editorFontSize,
    },
    developerMode: flag('developerMode', d.developerMode),
    midiEnabled: flag('midiEnabled', d.midiEnabled),
    showLocalLibrary: flag('showLocalLibrary', d.showLocalLibrary),
    openAfterImport: flag('openAfterImport', d.openAfterImport),
    proPresenterPlaylistName: text(
      'proPresenterPlaylistName',
      d.proPresenterPlaylistName,
    ),
    proPresenterEnabled: flag('proPresenterEnabled', d.proPresenterEnabled),
    proPresenterAddress: text('proPresenterAddress', d.proPresenterAddress),
    midiOutputName: text('midiOutputName', d.midiOutputName),
    midiProfile: pick(MidiProfileKind.values, 'midiProfile', d.midiProfile),
    midiChannel: (number('midiChannel')?.toInt() ?? d.midiChannel).clamp(1, 16),
    midiPreview: flag('midiPreview', d.midiPreview),
    projectionEnabled: flag('projectionEnabled', d.projectionEnabled),
    projectionTheme: pick(
      ProjectionTheme.values,
      'projectionTheme',
      d.projectionTheme,
    ),
    projectionFont: pick(
      ProjectionFont.values,
      'projectionFont',
      d.projectionFont,
    ),
    projectionAlign: pick(
      ProjectionAlign.values,
      'projectionAlign',
      d.projectionAlign,
    ),
    projectionLines: switch (number('projectionLines')?.toInt()) {
      final int v when projectionLineChoices.contains(v) => v,
      _ => d.projectionLines,
    },
    projectionCopyright: pick(
      ProjectionCopyright.values,
      'projectionCopyright',
      d.projectionCopyright,
    ),
    projectionMarkersAsText: flag(
      'projectionMarkersAsText',
      d.projectionMarkersAsText,
    ),
    projectionSecondLanguage: text(
      'projectionSecondLanguage',
      d.projectionSecondLanguage,
    ),
    projectionPreview: flag('projectionPreview', d.projectionPreview),
    projectionTurnsSlides: flag(
      'projectionTurnsSlides',
      d.projectionTurnsSlides,
    ),
    projectionShowLabel: flag('projectionShowLabel', d.projectionShowLabel),
    midiTakeOver: flag('midiTakeOver', d.midiTakeOver),
    songDisplay: switch (json['songDisplay']) {
      final String v => SongDisplay.fromJsonString(v),
      _ => d.songDisplay,
    },
  );
}

/// The actions of the quick button; one this version does not know (from a
/// newer one) or a repeated one is dropped, and with none left the standard
/// applies.
List<LiveQuickAction> _liveQuickActions(Object? value) {
  final byName = LiveQuickAction.values.asNameMap();
  final actions = {
    if (value is String)
      for (final name in value.split(',')) ?byName[name],
  }.take(AppSettings.maxLiveQuickActions);
  return actions.isEmpty
      ? AppSettings.defaultLiveQuickActions
      : List.unmodifiable(actions);
}

/// The custom tunings stored as a JSON text; an entry that is not a valid
/// tuning, or repeats an id, is dropped instead of the whole list.
List<Tuning> _customTunings(Object? value) {
  if (value is! String) return const [];
  Object? list;
  try {
    list = jsonDecode(value);
  } on FormatException {
    return const [];
  }
  if (list is! List) return const [];
  final seen = <String>{};
  return List.unmodifiable([
    for (final entry in list)
      if (Tuning.fromJson(entry) case final tuning?)
        if (seen.add(tuning.id)) tuning,
  ]);
}
