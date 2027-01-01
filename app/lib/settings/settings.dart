import 'package:chordpro/chordpro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/tuner.dart' show Tuning;
import '../data/database.dart' show NoteSpace, SongOverlay, VerseChords;
import '../sync/sync_backend.dart' show defaultServerUrl;
import '../data/person_name.dart' show NameFormat;
import '../midi/midi_profile.dart';
import '../projection/projection_state.dart';
import 'display_options.dart';
import 'settings_enums.dart';
import 'settings_json.dart';
import 'song_display.dart';

export '../data/person_name.dart' show NameFormat;
export '../midi/midi_profile.dart' show MidiProfileKind;
export 'display_options.dart';
export 'settings_enums.dart';
export 'settings_json.dart' show settingSyncScopes;
export 'settings_providers.dart';
export 'song_display.dart';
export 'user_settings_store.dart';

/// The settings (layer 4, ADR-0006): personal settings of the current
/// person (synced with the account, ADR-0027) combined with the settings of
/// this device. See [scopes].
@immutable
class AppSettings {
  const AppSettings({
    this.language = LanguageMode.system,
    this.notation = ChordNotation.international,
    this.chordView = ChordView.chords,
    this.numeralSpelling = NumeralSpelling.casing,
    this.nameFormat = NameFormat.nickname,
    this.chordStyle = ChordStyle.asWritten,
    this.chordSuperscript = false,
    this.displayMode = DisplayMode.lyricsAndChords,
    this.themeMode = ThemeMode.system,
    this.accent = AccentColor.brand,
    this.firstDayOfWeek = FirstDayOfWeek.auto,
    this.columns = ColumnMode.auto,
    this.pageTurn = PageTurnMode.full,
    this.liveAppearance = LiveAppearance.app,
    this.autoFit = true,
    this.noteSpace = NoteSpace.none,
    this.verseChords = VerseChords.all,
    this.stackedChoruses = false,
    this.setProgress = true,
    this.liveQuickButton = true,
    this.liveQuickActions = defaultLiveQuickActions,
    this.liveQuickButtonLeft = false,
    this.liveQuickLabels = false,
    this.chorusRepeat = ChorusRepeat.auto,
    this.fontSize = 20,
    this.instrument = 'guitar',
    this.bassStrings = 4,
    this.tunerReferencePitch = 440,
    this.tunerTuning = '',
    this.customTunings = const [],
    this.violinChords = ViolinChords.doubleStop,
    this.userName = '',
    this.diagrams = DiagramsPosition.off,
    this.chordTones = false,
    this.serverUrl = defaultServerUrl,
    this.syncMode = SyncMode.automatic,
    this.beatDisplay,
    this.edgeFlash,
    this.click,
    this.clickStart,
    this.clickDuration = ClickDuration.wholeSong,
    this.clickInBackground = ClickInBackground.stop,
    this.countInBars = 2,
    this.clickVolume = 0.8,
    this.clickAccent = true,
    this.clickSound = ClickSound.click,
    this.pitchClick = 0,
    this.pitchWoodblock = 0,
    this.pitchBeep = 0,
    this.clickSubdivision = Subdivision.standard,
    this.beatSubdivision = BeatSubdivision.off,
    this.beatSubdivisionStyle = BeatSubdivisionStyle.dots,
    this.beatPieFlowing = false,
    this.audioLatencyMs = 0,
    this.songMap,
    this.showAnnotations = true,
    this.showOutsideSequence = true,
    this.repeatedChorusOnce = false,
    this.annotationFinger = true,
    this.spaceStartsBeat = false,
    this.liveClock = false,
    this.liveClockFormat = ClockFormat.system,
    this.liveElapsed = false,
    this.liveBattery = false,
    this.drumPanelView = DrumPanelView.set,
    this.drumFontScale = 1.0,
    this.songDisplay = SongDisplay.classic,
    this.editorTypingAids = true,
    this.editorCommandRow = true,
    this.editorFontSize = 15,
    this.developerMode = false,
    this.midiEnabled = false,
    this.showLocalLibrary = true,
    this.openAfterImport = true,
    this.proPresenterPlaylistName = '',
    this.proPresenterEnabled = false,
    this.proPresenterAddress = '',
    this.midiOutputName = '',
    this.midiProfile = MidiProfileKind.nordStage3,
    this.midiChannel = 1,
    this.midiPreview = false,
    this.midiTakeOver = false,
    this.projectionEnabled = false,
    this.projectionTheme = ProjectionTheme.dark,
    this.projectionFont = ProjectionFont.sans,
    this.projectionAlign = ProjectionAlign.center,
    this.projectionLines = 8,
    this.projectionCopyright = ProjectionCopyright.everySlide,
    this.projectionMarkersAsText = false,
    this.projectionSecondLanguage = '',
    this.projectionPreview = false,
    this.projectionTurnsSlides = false,
    this.projectionShowLabel = true,
  });

  final LanguageMode language;
  final ChordNotation notation;

  /// Chord names, Nashville numbers or Roman numerals (ADR-0055).
  final ChordView chordView;

  /// How Roman numerals show the quality: `ii7` or `IIm7` (ADR-0059).
  final NumeralSpelling numeralSpelling;

  /// How the names of other people are shown in lists (ADR-0062).
  final NameFormat nameFormat;

  /// Spelling of chord suffixes (ADR-0022).
  final ChordStyle chordStyle;

  /// Extensions and modifiers raised (ADR-0022).
  final bool chordSuperscript;
  final DisplayMode displayMode;
  final ThemeMode themeMode;

  /// Accent colour of the app theme and of live mode.
  final AccentColor accent;

  /// First day of the week in the calendars of the app (#1837).
  final FirstDayOfWeek firstDayOfWeek;
  final ColumnMode columns;
  final PageTurnMode pageTurn;

  /// Stage appearance of live mode.
  final LiveAppearance liveAppearance;

  /// Fit the whole song on the screen (no scrolling) in live mode.
  final bool autoFit;

  /// Space for notes below the sequence in live mode for songs without
  /// their own choice (ADR-0082, #1714); synced with the account.
  final NoteSpace noteSpace;

  /// How verses show their chords on this device unless the song has its
  /// own choice (ADR-0040, #1493).
  final VerseChords verseChords;

  /// Choruses whose words change stacked on this device unless the song
  /// has its own choice (ADR-0040, #1493).
  final bool stackedChoruses;

  /// A progress bar of the set in live mode: the items of the set and the
  /// pages of the current song (ADR-0007).
  final bool setProgress;

  /// The floating button of live mode that opens the [liveQuickActions]
  /// (ADR-0007, #2097); with one action it triggers it directly.
  final bool liveQuickButton;

  /// One to [maxLiveQuickActions] actions, from the top down.
  final List<LiveQuickAction> liveQuickActions;

  /// The button at the bottom left instead of the bottom right.
  final bool liveQuickButtonLeft;

  /// The open actions with their names; otherwise only their icons.
  final bool liveQuickLabels;

  static const maxLiveQuickActions = 5;
  static const defaultLiveQuickActions = [
    LiveQuickAction.leave,
    LiveQuickAction.overview,
    LiveQuickAction.controls,
  ];
  final ChorusRepeat chorusRepeat;

  /// Base font size for lyrics in logical pixels.
  final double fontSize;

  /// Instrument type for conditional directives and chord diagrams
  /// (ADR-0012), e.g. `guitar`, `ukulele`, `violin` or a free text.
  final String instrument;

  /// Strings of the bass for chord diagrams (4 or 5, #940); only used when
  /// [instrument] is a bass.
  final int bassStrings;

  /// What the chord diagrams of a violin show (#1499); only used when
  /// [instrument] is a violin.
  final ViolinChords violinChords;

  /// The frequency of A4 the tuner aims at, in Hz (ADR-0085).
  final int tunerReferencePitch;
  static const minTunerReferencePitch = 415;
  static const maxTunerReferencePitch = 466;

  /// The id of the tuning chosen last in the tuner ([Tuning.id]); empty,
  /// or unknown, for the standard tuning of the [instrument] (ADR-0085).
  final String tunerTuning;

  /// The tunings the user defined for the tuner (ADR-0085).
  final List<Tuning> customTunings;

  /// The tuning the tuner starts with: the one chosen last, otherwise the
  /// standard tuning of the [instrument].
  Tuning get startTuning =>
      Tuning.find(tunerTuning, customTunings) ??
      Tuning.of(instrument, bassStrings: bassStrings);

  /// Choices for [bassStrings].
  static const bassStringCounts = [4, 5];

  /// User name for conditional directives (e.g. a voice like `alto`).
  final String userName;

  /// Chord diagrams of all chords of a song (ADR-0012).
  final DiagramsPosition diagrams;

  /// Whether the chord diagrams name the tones of each chord, e.g.
  /// `D F# A` (#1497); instruments without a diagram show only these.
  final bool chordTones;

  /// setDING server for accounts and sync (ADR-0004); changeable for a
  /// local test server (`make backend`).
  final String serverUrl;

  /// When syncs start.
  final SyncMode syncMode;

  // Beat and click (ADR-0026). The nullable ones follow the instrument
  // until they are set: on for drums, off for the others.

  /// Beat dots in the live header and the count-in numbers.
  final bool? beatDisplay;

  /// The edge of the screen flashes on each beat (drums only).
  final bool? edgeFlash;

  /// Audible click.
  final bool? click;

  /// Automatic or manual start.
  final ClickStart? clickStart;
  final ClickDuration clickDuration;
  final ClickInBackground clickInBackground;

  /// Bars of the count-in: 0 (none), 1 or 2.
  final int countInBars;

  /// Volume of the click, 0 to [maxClickVolume] (above 1 louder than the
  /// rendered click, #1789).
  final double clickVolume;

  /// The 1 of a bar sounds different.
  final bool clickAccent;
  final ClickSound clickSound;

  /// Semitones each click sound is shifted by, from -[maxClickPitch] to
  /// [maxClickPitch] (#2185).
  final int pitchClick;
  final int pitchWoodblock;
  final int pitchBeep;

  /// The pitch of the chosen [clickSound].
  int get clickPitch => switch (clickSound) {
    ClickSound.click => pitchClick,
    ClickSound.woodblock => pitchWoodblock,
    ClickSound.beep => pitchBeep,
  };

  /// The same with the pitch of [sound] set; the other sounds keep theirs.
  AppSettings withPitch(ClickSound sound, int pitch) => switch (sound) {
    ClickSound.click => copyWith(pitchClick: pitch),
    ClickSound.woodblock => copyWith(pitchWoodblock: pitch),
    ClickSound.beep => copyWith(pitchBeep: pitch),
  };

  /// Quieter clicks between the beats; a song's personal overlay can
  /// choose another (#698).
  final Subdivision clickSubdivision;

  /// Subdivisions shown between the beats of the large beat display, with
  /// or without the click (#1743).
  final BeatSubdivision beatSubdivision;

  /// Small dots between the beats or rings around them (#1744).
  final BeatSubdivisionStyle beatSubdivisionStyle;

  /// The pie fills continuously like a clock hand instead of piece by
  /// piece (#1745).
  final bool beatPieFlowing;

  /// Delay of the audio output (e.g. Bluetooth headphones); the display is
  /// shifted by it so that it matches what is heard.
  final int audioLatencyMs;

  /// Song map instead of the chord sheet (drums only).
  final bool? songMap;

  /// Personal freehand annotations are shown (ADR-0032).
  final bool showAnnotations;

  /// In live mode, the parts outside the song sequence are
  /// shown dimmed instead of hidden (ADR-0007).
  final bool showOutsideSequence;

  /// A chorus written out again word for word is shown only the first time
  /// (#955): later copies are left out in the song view and live mode.
  final bool repeatedChorusOnce;

  /// Fingers draw annotations too, not only a stylus or a mouse; for
  /// devices without a stylus (ADR-0032).
  final bool annotationFinger;

  /// Space starts and stops the beat in live mode instead of turning
  /// forward (#969), like Enter; it depends on the keyboard or page turner
  /// of the device.
  final bool spaceStartsBeat;

  /// The time of day in the info line of live mode (#1505, ADR-0007): the
  /// system clock is hidden in full screen. Depends on the screen, like the
  /// rest of the live appearance.
  final bool liveClock;

  /// How [liveClock] writes the time.
  final ClockFormat liveClockFormat;

  /// The playing time in the info line of live mode (#1505): the minutes
  /// since live mode opened.
  final bool liveElapsed;

  /// The battery level in the info line of live mode (#1515): full screen
  /// hides the one of the system.
  final bool liveBattery;

  /// Set or song map beside the beat on small screens in drummer mode
  /// (ADR-0026, #952); it depends on the screen, so it stays on the device.
  final DrumPanelView drumPanelView;

  /// The font scale of the drummer view (ADR-0026, #1757): one value for
  /// the set list and the song map of every song, as the drummer reads
  /// them from the kit; it depends on the screen, so it stays on the
  /// device.
  final double drumFontScale;

  /// The editor closes brackets, quotes and section blocks and renames a
  /// section's start and end together (#747, #754, #755); off for people
  /// who prefer to type everything themselves (#757).
  final bool editorTypingAids;

  /// The second row of the editor's toolbar with the line and chord commands
  /// (#1973), on screens larger than a phone.
  final bool editorCommandRow;

  /// Font size of the text in the ChordPro editor in logical pixels (#1891).
  final double editorFontSize;

  /// Shows the *Development* settings category with experimental and test
  /// features, e.g. the MIDI test; off for normal users (#559).
  final bool developerMode;

  /// Styles of the song display per section type (ADR-0033).
  final SongDisplay songDisplay;

  // MIDI program changes to a keyboard (ADR-0039), on this device.

  /// Program changes are sent to the keyboard; off by default.
  final bool midiEnabled;

  /// The local library "On this device" is shown (ADR-0054); only switched
  /// off when signed in, signed out it is always shown.
  final bool showLocalLibrary;

  /// A single song imported from files opens right after the import
  /// (#1027); remembered from the checkbox of the import dialog.
  final bool openAfterImport;

  /// The pattern for the name of a playlist created in ProPresenter
  /// (ADR-0086, #1858), e.g. `{yyyy}-{mm}-{dd}-{name}`; empty for the
  /// name of the set.
  final String proPresenterPlaylistName;

  /// Sets can be exported to ProPresenter (ADR-0086); off by default, on
  /// this device.
  final bool proPresenterEnabled;

  /// The address of ProPresenter with its port, e.g. `192.168.1.50:1025`;
  /// empty until one is entered. Belongs to the place, so to this device.
  final String proPresenterAddress;

  /// The MIDI output, remembered by its name (device ids change when it is
  /// plugged in again); empty for none.
  final String midiOutputName;

  /// The device profile that translates programs for the musician.
  final MidiProfileKind midiProfile;

  /// The MIDI channel 1–16, the keyboard's global channel.
  final int midiChannel;

  /// Live mode offers the lyrics projection (ADR-0068 §11, #2146); off by
  /// default, on this device.
  final bool projectionEnabled;

  /// The lyrics projection (ADR-0068 §11): device settings, as the
  /// projector belongs to the place, not to the person.
  final ProjectionTheme projectionTheme;
  final ProjectionFont projectionFont;
  final ProjectionAlign projectionAlign;

  /// Lines of text per slide (one of [projectionLineChoices]).
  final int projectionLines;
  final ProjectionCopyright projectionCopyright;

  /// A set marker shows its text instead of a black slide.
  final bool projectionMarkersAsText;

  /// A song language code (ADR-0053) projected beside the song when it has
  /// a version in it; empty for none.
  final String projectionSecondLanguage;

  /// The next slide below the current one, for a confidence monitor.
  final bool projectionPreview;

  /// Turning forward or back in live mode moves the projected slides
  /// first, then the page or the song (#1181).
  final bool projectionTurnsSlides;

  /// The section of a slide shown small above the lyrics (#1185).
  final bool projectionShowLabel;

  /// The live mode's program picker sends each choice to the keyboard at
  /// once, to hear it before saving (#607); off by default.
  final bool midiPreview;

  /// While the live mode's program sheet is open, it listens to the
  /// keyboard and offers to take over the program chosen on it (#608),
  /// for profiles that support it; off by default.
  final bool midiTakeOver;

  /// The profile of [midiProfile].
  MidiProfile get midiDeviceProfile => MidiProfile.of(midiProfile);

  static const maxAudioLatencyMs = 500;

  /// Highest click volume: 200 %.
  static const maxClickVolume = 2.0;

  /// The click sounds can be shifted by an octave down or up.
  static const maxClickPitch = 12;

  /// Whether the instrument is keyboard: only then the keyboard MIDI
  /// settings are offered and used (ADR-0039).
  bool get isKeyboard => instrument.trim().toLowerCase() == 'keyboard';

  /// Whether MIDI program changes are in use on this device: switched on
  /// and the instrument is keyboard (ADR-0039). The device settings and the
  /// stored programs are kept for another instrument.
  bool get midiActive => midiEnabled && isKeyboard;

  /// Whether the instrument is drums (ADR-0026).
  bool get isDrums => instrument.trim().toLowerCase() == 'drums';

  /// Whether the instrument is vocals.
  bool get isVocals => isVocalsInstrument(instrument);

  /// Whether [instrument] is vocals.
  static bool isVocalsInstrument(String instrument) =>
      instrument.trim().toLowerCase() == 'vocals';

  /// These settings with [instrument] chosen (#1001): picking vocals turns
  /// on [DisplayMode.lyricsOnly], leaving vocals with lyrics only brings the
  /// chords back. The content can still be changed by hand afterwards.
  AppSettings withInstrument(String instrument) {
    final toVocals = isVocalsInstrument(instrument);
    final mode = switch ((isVocals, toVocals)) {
      (false, true) => DisplayMode.lyricsOnly,
      (true, false) when displayMode == DisplayMode.lyricsOnly =>
        DisplayMode.lyricsAndChords,
      _ => displayMode,
    };
    return copyWith(instrument: instrument, displayMode: mode);
  }

  bool get showBeat => beatDisplay ?? isDrums;
  bool get showEdgeFlash => isDrums && (edgeFlash ?? true);
  bool get playClick => click ?? isDrums;
  ClickStart get beatStart =>
      clickStart ?? (isDrums ? ClickStart.automatic : ClickStart.manual);
  bool get showSongMap => isDrums && (songMap ?? true);

  /// Whether the click's subdivision is used: heard in the click, or shown
  /// as the click's in the beat display (#1743).
  bool get usesClickSubdivision =>
      playClick || (showBeat && beatSubdivision == BeatSubdivision.asClick);

  /// Whether live mode has a beat at all (display or click).
  bool get beatEnabled => showBeat || playClick || showEdgeFlash;

  /// Instrument presets offered in the settings.
  static const instruments = [
    'guitar',
    'ukulele',
    'violin',
    'bass',
    'keyboard',
    'vocals',
    'drums',
  ];

  /// Selection context for conditional ChordPro directives.
  SelectorContext get selectors => SelectorContext(
    instrument: instrument.trim().isEmpty ? null : instrument.trim(),
    user: userName.trim().isEmpty ? null : userName.trim(),
  );

  static const minFontSize = 12.0;
  static const maxFontSize = 40.0;

  /// The range of [editorFontSize].
  static const minEditorFontSize = 12.0;
  static const maxEditorFontSize = 32.0;

  /// The range of [drumFontScale], as the font of a song in live mode.
  static const minDrumFontScale = 0.5;
  static const maxDrumFontScale = 2.5;

  /// Highest column count allowed in live mode.
  int get maxColumns => switch (columns) {
    ColumnMode.auto => 4,
    ColumnMode.one => 1,
    ColumnMode.two => 2,
    ColumnMode.three => 3,
  };

  Locale? get locale => switch (language) {
    LanguageMode.system => null,
    LanguageMode.de => const Locale('de', 'CH'),
    LanguageMode.en => const Locale('en'),
    LanguageMode.it => const Locale('it'),
    LanguageMode.fr => const Locale('fr'),
    LanguageMode.es => const Locale('es'),
    LanguageMode.pt => const Locale('pt'),
  };

  AppSettings copyWith({
    LanguageMode? language,
    ChordNotation? notation,
    ChordView? chordView,
    NumeralSpelling? numeralSpelling,
    NameFormat? nameFormat,
    ChordStyle? chordStyle,
    bool? chordSuperscript,
    DisplayMode? displayMode,
    ThemeMode? themeMode,
    AccentColor? accent,
    FirstDayOfWeek? firstDayOfWeek,
    ColumnMode? columns,
    PageTurnMode? pageTurn,
    LiveAppearance? liveAppearance,
    bool? autoFit,
    NoteSpace? noteSpace,
    VerseChords? verseChords,
    bool? stackedChoruses,
    bool? setProgress,
    bool? liveQuickButton,
    List<LiveQuickAction>? liveQuickActions,
    bool? liveQuickButtonLeft,
    bool? liveQuickLabels,
    ChorusRepeat? chorusRepeat,
    double? fontSize,
    String? instrument,
    int? bassStrings,
    int? tunerReferencePitch,
    String? tunerTuning,
    List<Tuning>? customTunings,
    ViolinChords? violinChords,
    String? userName,
    DiagramsPosition? diagrams,
    bool? chordTones,
    String? serverUrl,
    SyncMode? syncMode,
    bool? beatDisplay,
    bool? edgeFlash,
    bool? click,
    ClickStart? clickStart,
    ClickDuration? clickDuration,
    ClickInBackground? clickInBackground,
    int? countInBars,
    double? clickVolume,
    bool? clickAccent,
    ClickSound? clickSound,
    int? pitchClick,
    int? pitchWoodblock,
    int? pitchBeep,
    Subdivision? clickSubdivision,
    BeatSubdivision? beatSubdivision,
    BeatSubdivisionStyle? beatSubdivisionStyle,
    bool? beatPieFlowing,
    int? audioLatencyMs,
    bool? songMap,
    bool? showAnnotations,
    bool? showOutsideSequence,
    bool? repeatedChorusOnce,
    bool? annotationFinger,
    bool? spaceStartsBeat,
    bool? liveClock,
    ClockFormat? liveClockFormat,
    bool? liveElapsed,
    bool? liveBattery,
    DrumPanelView? drumPanelView,
    double? drumFontScale,
    SongDisplay? songDisplay,
    bool? editorTypingAids,
    bool? editorCommandRow,
    double? editorFontSize,
    bool? developerMode,
    bool? midiEnabled,
    bool? showLocalLibrary,
    bool? openAfterImport,
    String? proPresenterPlaylistName,
    bool? proPresenterEnabled,
    String? proPresenterAddress,
    String? midiOutputName,
    MidiProfileKind? midiProfile,
    int? midiChannel,
    bool? midiPreview,
    bool? midiTakeOver,
    bool? projectionEnabled,
    ProjectionTheme? projectionTheme,
    ProjectionFont? projectionFont,
    ProjectionAlign? projectionAlign,
    int? projectionLines,
    ProjectionCopyright? projectionCopyright,
    bool? projectionMarkersAsText,
    String? projectionSecondLanguage,
    bool? projectionPreview,
    bool? projectionTurnsSlides,
    bool? projectionShowLabel,
  }) => AppSettings(
    language: language ?? this.language,
    notation: notation ?? this.notation,
    chordView: chordView ?? this.chordView,
    numeralSpelling: numeralSpelling ?? this.numeralSpelling,
    nameFormat: nameFormat ?? this.nameFormat,
    chordStyle: chordStyle ?? this.chordStyle,
    chordSuperscript: chordSuperscript ?? this.chordSuperscript,
    displayMode: displayMode ?? this.displayMode,
    themeMode: themeMode ?? this.themeMode,
    accent: accent ?? this.accent,
    firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
    columns: columns ?? this.columns,
    pageTurn: pageTurn ?? this.pageTurn,
    liveAppearance: liveAppearance ?? this.liveAppearance,
    autoFit: autoFit ?? this.autoFit,
    noteSpace: noteSpace ?? this.noteSpace,
    verseChords: verseChords ?? this.verseChords,
    stackedChoruses: stackedChoruses ?? this.stackedChoruses,
    setProgress: setProgress ?? this.setProgress,
    liveQuickButton: liveQuickButton ?? this.liveQuickButton,
    liveQuickActions: liveQuickActions ?? this.liveQuickActions,
    liveQuickButtonLeft: liveQuickButtonLeft ?? this.liveQuickButtonLeft,
    liveQuickLabels: liveQuickLabels ?? this.liveQuickLabels,
    chorusRepeat: chorusRepeat ?? this.chorusRepeat,
    instrument: instrument ?? this.instrument,
    bassStrings: bassStrings ?? this.bassStrings,
    tunerReferencePitch: tunerReferencePitch ?? this.tunerReferencePitch,
    tunerTuning: tunerTuning ?? this.tunerTuning,
    customTunings: customTunings ?? this.customTunings,
    violinChords: violinChords ?? this.violinChords,
    userName: userName ?? this.userName,
    diagrams: diagrams ?? this.diagrams,
    chordTones: chordTones ?? this.chordTones,
    fontSize: fontSize ?? this.fontSize,
    serverUrl: serverUrl ?? this.serverUrl,
    syncMode: syncMode ?? this.syncMode,
    beatDisplay: beatDisplay ?? this.beatDisplay,
    edgeFlash: edgeFlash ?? this.edgeFlash,
    click: click ?? this.click,
    clickStart: clickStart ?? this.clickStart,
    clickDuration: clickDuration ?? this.clickDuration,
    clickInBackground: clickInBackground ?? this.clickInBackground,
    countInBars: countInBars ?? this.countInBars,
    clickVolume: clickVolume ?? this.clickVolume,
    clickAccent: clickAccent ?? this.clickAccent,
    clickSound: clickSound ?? this.clickSound,
    pitchClick: pitchClick ?? this.pitchClick,
    pitchWoodblock: pitchWoodblock ?? this.pitchWoodblock,
    pitchBeep: pitchBeep ?? this.pitchBeep,
    clickSubdivision: clickSubdivision ?? this.clickSubdivision,
    beatSubdivision: beatSubdivision ?? this.beatSubdivision,
    beatSubdivisionStyle: beatSubdivisionStyle ?? this.beatSubdivisionStyle,
    beatPieFlowing: beatPieFlowing ?? this.beatPieFlowing,
    audioLatencyMs: audioLatencyMs ?? this.audioLatencyMs,
    songMap: songMap ?? this.songMap,
    showAnnotations: showAnnotations ?? this.showAnnotations,
    showOutsideSequence: showOutsideSequence ?? this.showOutsideSequence,
    repeatedChorusOnce: repeatedChorusOnce ?? this.repeatedChorusOnce,
    annotationFinger: annotationFinger ?? this.annotationFinger,
    spaceStartsBeat: spaceStartsBeat ?? this.spaceStartsBeat,
    liveClock: liveClock ?? this.liveClock,
    liveClockFormat: liveClockFormat ?? this.liveClockFormat,
    liveElapsed: liveElapsed ?? this.liveElapsed,
    liveBattery: liveBattery ?? this.liveBattery,
    drumPanelView: drumPanelView ?? this.drumPanelView,
    drumFontScale: drumFontScale ?? this.drumFontScale,
    songDisplay: songDisplay ?? this.songDisplay,
    editorTypingAids: editorTypingAids ?? this.editorTypingAids,
    editorCommandRow: editorCommandRow ?? this.editorCommandRow,
    editorFontSize: editorFontSize ?? this.editorFontSize,
    developerMode: developerMode ?? this.developerMode,
    midiEnabled: midiEnabled ?? this.midiEnabled,
    showLocalLibrary: showLocalLibrary ?? this.showLocalLibrary,
    openAfterImport: openAfterImport ?? this.openAfterImport,
    proPresenterPlaylistName:
        proPresenterPlaylistName ?? this.proPresenterPlaylistName,
    proPresenterEnabled: proPresenterEnabled ?? this.proPresenterEnabled,
    proPresenterAddress: proPresenterAddress ?? this.proPresenterAddress,
    midiOutputName: midiOutputName ?? this.midiOutputName,
    midiProfile: midiProfile ?? this.midiProfile,
    midiChannel: midiChannel ?? this.midiChannel,
    midiPreview: midiPreview ?? this.midiPreview,
    midiTakeOver: midiTakeOver ?? this.midiTakeOver,
    projectionEnabled: projectionEnabled ?? this.projectionEnabled,
    projectionTheme: projectionTheme ?? this.projectionTheme,
    projectionFont: projectionFont ?? this.projectionFont,
    projectionAlign: projectionAlign ?? this.projectionAlign,
    projectionLines: projectionLines ?? this.projectionLines,
    projectionCopyright: projectionCopyright ?? this.projectionCopyright,
    projectionMarkersAsText:
        projectionMarkersAsText ?? this.projectionMarkersAsText,
    projectionSecondLanguage:
        projectionSecondLanguage ?? this.projectionSecondLanguage,
    projectionPreview: projectionPreview ?? this.projectionPreview,
    projectionTurnsSlides: projectionTurnsSlides ?? this.projectionTurnsSlides,
    projectionShowLabel: projectionShowLabel ?? this.projectionShowLabel,
  );

  /// Which settings follow the person (synced with the account) and which
  /// stay on the device (ADR-0027). Every key of [toJson] has a scope; a
  /// test checks that a new setting gets one.
  static const scopes = settingSyncScopes;

  /// The keys of [scope].
  static Iterable<String> keysOf(SettingSyncScope scope) =>
      scopes.entries.where((e) => e.value == scope).map((e) => e.key);

  /// The settings as JSON values (enums by name), keyed as stored.
  Map<String, Object> toJson() => encodeSettings(this);

  /// Settings from JSON values; a missing key, a value of the wrong type or
  /// an unknown value (e.g. from a newer app version) gives the default.
  static AppSettings fromJson(Map<String, Object?> json) =>
      decodeSettings(json);

  /// The values of [keys] stored in [prefs] (flat keys, as before
  /// ADR-0027); missing keys are left out.
  static Map<String, Object> readPrefs(
    SharedPreferences prefs,
    Iterable<String> keys,
  ) => {
    for (final key in keys)
      if (prefs.get(key) case final Object value) key: value,
  };

  /// Stores [values] as flat keys in [prefs].
  static Future<void> writePrefs(
    SharedPreferences prefs,
    Map<String, Object?> values,
  ) async {
    for (final MapEntry(:key, :value) in values.entries) {
      switch (value) {
        case final bool v:
          await prefs.setBool(key, v);
        case final int v:
          await prefs.setInt(key, v);
        case final double v:
          await prefs.setDouble(key, v);
        case final String v:
          await prefs.setString(key, v);
        case null:
          await prefs.remove(key);
      }
    }
  }
}

/// How a song shows its verses and choruses: its own choice (layer 3,
/// ADR-0006), otherwise the setting of the device (ADR-0040, #1493).
extension SongOverlayVerseChords on SongOverlay {
  VerseChords verseChordsOn(AppSettings settings) =>
      verseChords ?? settings.verseChords;

  bool stackedChorusesOn(AppSettings settings) =>
      stackedChoruses ?? settings.stackedChoruses;
}

/// The space for notes of a song in live mode: its own choice (layer 3,
/// ADR-0006), otherwise the personal setting (ADR-0082, #1714).
extension SongOverlayNoteSpace on SongOverlay {
  NoteSpace noteSpaceOn(AppSettings settings) =>
      noteSpace ?? settings.noteSpace;
}
