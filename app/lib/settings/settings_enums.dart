/// The kinds of the app's settings ([AppSettings]).
library;

import 'package:chordpro/chordpro.dart' show Subdivision;

/// UI language setting (ADR-0008).
enum LanguageMode { system, de, en, it, fr, es, pt }

/// First day of the week in the calendars of the app (#1837).
enum FirstDayOfWeek {
  /// As the language of the app has it.
  auto,

  monday,

  sunday,
}

/// What is shown of a song.
enum DisplayMode { lyricsAndChords, lyricsOnly }

/// Number of columns in live mode. When fitting to the screen this is the
/// maximum; `auto` allows up to four columns.
enum ColumnMode { auto, one, two, three }

/// How far a page turn moves.
enum PageTurnMode { full, half }

/// How the clock of live mode writes the time (#1505).
enum ClockFormat {
  /// As the device and the language write it.
  system,

  /// 14:05.
  h24,

  /// 2:05 PM.
  h12,
}

/// Appearance of live mode on stage, independent of the app theme
/// (ADR-0007).
enum LiveAppearance {
  /// As the app theme (light or dark).
  app,

  /// Dark, also when the app is light.
  dark,

  /// True black background, e.g. for OLED screens.
  black,
}

/// Accent colour of the app (issue #300): a curated set of seeds that each
/// give a light and a dark colour scheme as calm and readable as the brand
/// blue; the colours are defined in `ui/theme.dart`. [red] is the colour of
/// the former RealChord logo.
enum AccentColor { brand, red, amber, green, teal, purple, pink }

/// When the beat and the click start in live mode (ADR-0026).
enum ClickStart {
  /// With a count-in whenever a song is shown.
  automatic,

  /// By a tap on the tempo, a long press of the forward pedal or Enter.
  manual,
}

/// How long the click plays (ADR-0026).
enum ClickDuration { wholeSong, countIn }

/// What the beat and the click do when the app goes to the background
/// (minimised, another app opened, the screen locked; ADR-0026, #424).
enum ClickInBackground {
  /// They stop; the beat is started again by hand.
  stop,

  /// They keep playing (e.g. to look at another app during a song).
  keepPlaying,
}

/// Which subdivisions the large beat display shows between the beats
/// (ADR-0026, #1743): the standard ([off]: none, in compound meters such as
/// 6/8 the eighths, #1961), those of the click (the song's personal choice,
/// else the setting) or a fixed one, also without the click.
enum BeatSubdivision {
  off,
  asClick,
  eighths,
  sixteenths,
  triplets;

  /// The subdivision shown, given the click's subdivision of the song.
  Subdivision resolve(Subdivision click) => switch (this) {
    off => Subdivision.off,
    asClick => click,
    eighths => Subdivision.eighths,
    sixteenths => Subdivision.sixteenths,
    triplets => Subdivision.triplets,
  };
}

/// How the large beat display shows the subdivisions: small dots between
/// the beats, rings around the beat dots (#1744) or each beat as a pie
/// whose pieces fill clockwise (#1745), or a ball that bounces from beat
/// to beat (#1746).
enum BeatSubdivisionStyle { dots, rings, pie, ball }

/// Sound of the click (ADR-0026), synthesised by the click engine.
enum ClickSound { click, woodblock, beep }

/// What the drum panel shows below or beside the beat on small screens
/// (ADR-0026, #952).
enum DrumPanelView {
  /// The songs of the set with tempo and time signature.
  set,

  /// The song map of the current song.
  songMap,
}

/// What the quick button of live mode can do (ADR-0007, #2097), in the order
/// offered in the settings. Stored by name. Whether a new action of live
/// mode becomes one is the owner's decision (docs/development/ui-design.md).
enum LiveQuickAction {
  controls,
  overview,
  leave,
  draw,
  annotations,
  key,
  capo,
  font,
  chordView,
  beat,
  sendProgram,
  sync,
  project,
  report,
}

/// When syncs start (ADR-0004); "Sync now" is always available.
enum SyncMode {
  /// At start, after local changes, on server changes and periodically;
  /// the default (#1471).
  automatic,

  /// Once at start and after signing in.
  onStart,

  /// Only with "Sync now".
  manual,
}

/// Whether a setting follows the person or stays on the device (ADR-0027).
enum SettingSyncScope {
  /// Synced with the account: the same on all devices of a person.
  personal,

  /// Never synced: depends on the screen, audio output or network.
  device,
}
