import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'settings_category.dart';

/// An option of the settings that the search finds (#1462): its title as
/// the settings screen shows it, the category it is in and, where the title
/// alone is ambiguous (the projection's font next to the song's), its
/// section.
typedef SettingsSearchEntry = ({
  String title,
  SettingsCategory category,
  String? section,
});

/// Every option of the settings categories, so a person finds one without
/// opening each category (#1462).
///
/// `settings_search_test.dart` renders every category and fails when one of
/// its options is missing here, so a new option is added in the same change.
List<SettingsSearchEntry> settingsSearchEntries(AppLocalizations l10n) {
  SettingsSearchEntry e(SettingsCategory c, String title) =>
      (title: title, category: c, section: null);
  SettingsSearchEntry projection(String title) => (
    title: title,
    category: SettingsCategory.live,
    section: l10n.settingsHeadingProjection,
  );
  SettingsSearchEntry proPresenter(String title) => (
    title: title,
    category: SettingsCategory.live,
    section: l10n.proPresenterTitle,
  );
  const general = SettingsCategory.general;
  const display = SettingsCategory.display;
  const songDisplay = SettingsCategory.songDisplay;
  const musician = SettingsCategory.musician;
  const live = SettingsCategory.live;
  const midi = SettingsCategory.midi;
  const about = SettingsCategory.about;
  const development = SettingsCategory.development;
  return [
    e(general, l10n.settingsLanguage),
    e(general, l10n.settingsTheme),
    e(general, l10n.settingsFirstDayOfWeek),
    e(general, l10n.settingsAccent),
    e(general, l10n.settingsEditorFontSize),
    e(general, l10n.settingsEditorCommandRow),
    e(general, l10n.settingsEditorTypingAids),
    e(general, l10n.settingsDeveloperMode),
    e(display, l10n.settingsChordView),
    e(display, l10n.settingsNotation),
    e(display, l10n.settingsNumeralSpelling),
    e(display, l10n.settingsChordStyle),
    e(display, l10n.settingsChordSuperscript),
    e(display, l10n.settingsDisplayMode),
    e(display, l10n.settingsChorusRepeat),
    e(display, l10n.settingsRepeatedChorusOnce),
    e(display, l10n.settingsShowOutsideSequence),
    e(display, l10n.settingsShowAnnotations),
    e(display, l10n.settingsSetProgress),
    e(display, l10n.settingsLiveQuickButton),
    e(display, l10n.settingsLiveQuickActions),
    e(display, l10n.settingsLiveQuickLabels),
    e(display, l10n.settingsLiveQuickButtonLeft),
    e(songDisplay, l10n.songDisplayPreset),
    e(songDisplay, l10n.songDisplayFont),
    e(songDisplay, l10n.songDisplayCustomise),
    e(musician, l10n.settingsInstrument),
    e(musician, l10n.settingsBassStrings),
    e(musician, l10n.settingsViolinChords),
    e(musician, l10n.settingsUserName),
    e(musician, l10n.settingsDiagrams),
    e(musician, l10n.settingsChordTones),
    e(musician, l10n.settingsSongMap),
    e(musician, l10n.settingsBeatDisplay),
    e(musician, l10n.settingsBeatSubdivision),
    e(musician, l10n.settingsBeatSubdivisionStyle),
    e(musician, l10n.settingsBeatPieFlowing),
    e(musician, l10n.settingsClick),
    e(musician, l10n.settingsClickSound),
    e(musician, l10n.settingsClickPitch),
    e(musician, l10n.settingsClickAccent),
    e(musician, l10n.settingsClickSubdivision),
    e(musician, l10n.settingsCountIn),
    e(musician, l10n.settingsClickStart),
    e(musician, l10n.settingsClickDuration),
    e(musician, l10n.settingsClickInBackground),
    e(musician, l10n.settingsEdgeFlash),
    e(live, l10n.verseChords),
    e(live, l10n.chorusesStacked),
    e(live, l10n.settingsFontSize),
    e(live, l10n.settingsAutoFit),
    e(live, l10n.noteSpace),
    e(live, l10n.settingsColumns),
    e(live, l10n.settingsLiveAppearance),
    e(live, l10n.settingsLiveClock),
    e(live, l10n.settingsLiveClockFormat),
    e(live, l10n.settingsLiveElapsed),
    e(live, l10n.settingsLiveBattery),
    e(live, l10n.settingsPageTurn),
    e(live, l10n.settingsPageTurnerUse),
    e(live, l10n.settingsSpaceStartsBeat),
    e(live, l10n.settingsAnnotationFinger),
    e(live, l10n.settingsClickVolume),
    e(live, l10n.settingsAudioLatency),
    e(live, l10n.audioLatencyCalibrate),
    e(live, l10n.settingsProjectionEnabled),
    projection(l10n.settingsProjectionAddress),
    projection(l10n.settingsProjectionFont),
    projection(l10n.settingsProjectionColours),
    projection(l10n.settingsProjectionAlign),
    projection(l10n.settingsProjectionLines),
    projection(l10n.settingsProjectionShowLabel),
    projection(l10n.settingsProjectionMarkers),
    projection(l10n.settingsProjectionPreview),
    projection(l10n.settingsProjectionSecondLanguage),
    projection(l10n.settingsProjectionCopyright),
    projection(l10n.settingsProjectionTurnsSlides),
    e(live, l10n.proPresenterEnabled),
    proPresenter(l10n.proPresenterTestAddress),
    proPresenter(l10n.proPresenterConnection),
    proPresenter(l10n.proPresenterPlaylistName),
    e(midi, l10n.settingsMidiEnabled),
    e(midi, l10n.settingsMidiOutput),
    e(midi, l10n.settingsMidiProfile),
    e(midi, l10n.settingsMidiChannel),
    e(midi, l10n.settingsMidiTakeOver),
    e(about, l10n.settingsDocs),
    e(about, l10n.introductionShow),
    e(about, l10n.settingsLogCopy),
    e(about, l10n.showLocalLibrary),
    e(about, l10n.backupAll),
    e(about, l10n.backupRestore),
    e(about, l10n.autoBackupSwitch),
    e(development, l10n.midiTestTitle),
    e(development, l10n.proPresenterTestTitle),
  ];
}

/// What the search shows for [query]: the categories whose title or hint
/// match, then the options whose title matches, both only of the
/// categories for which [visible] is true. Every word of [query] must
/// appear, ignoring case and accents.
({List<SettingsCategory> categories, List<SettingsSearchEntry> options})
searchSettings(
  AppLocalizations l10n,
  String query, {
  required bool Function(SettingsCategory) visible,
}) {
  final words = _fold(query).split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return (categories: const [], options: const []);
  bool matches(String text) {
    final folded = _fold(text);
    return words.every(folded.contains);
  }

  return (
    categories: [
      for (final c in SettingsCategory.values)
        if (visible(c) && matches('${c.title(l10n)} ${c.hint(l10n)}')) c,
    ],
    options: [
      for (final entry in settingsSearchEntries(l10n))
        if (visible(entry.category) && matches(entry.title)) entry,
    ],
  );
}

/// [text] in lower case without accents, so "Akkord" finds "akkord" and
/// "Thème" finds "theme".
String _fold(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_plain[char] ?? char);
  }
  return buffer.toString();
}

const _plain = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', //
  'ç': 'c',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', //
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i', //
  'ñ': 'n',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u', //
};

/// Scrolls [builder]'s scroll view to the option titled [option] once it is
/// shown (#1462).
///
/// The sections are built as they scroll into view, so while the option is
/// not built yet it scrolls on by a screen and looks again.
class SettingsOptionScroller extends StatefulWidget {
  const SettingsOptionScroller({
    super.key,
    required this.option,
    required this.builder,
  });

  final String? option;
  final Widget Function(ScrollController controller) builder;

  @override
  State<SettingsOptionScroller> createState() => _SettingsOptionScrollerState();
}

class _SettingsOptionScrollerState extends State<SettingsOptionScroller> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.option != null) _next(0);
  }

  void _next(int attempt) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _look(attempt));

  void _look(int attempt) {
    if (!mounted || !_controller.hasClients) return;
    final found = _find(context, widget.option!);
    if (found != null) {
      Scrollable.ensureVisible(
        found,
        alignment: 0.2,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      return;
    }
    final position = _controller.position;
    if (attempt >= 30 || position.pixels >= position.maxScrollExtent) {
      _controller.jumpTo(0);
      return;
    }
    _controller.jumpTo(
      (position.pixels + position.viewportDimension).clamp(
        0,
        position.maxScrollExtent,
      ),
    );
    _next(attempt + 1);
  }

  /// The tile titled [title] below [root], if it is built.
  static BuildContext? _find(BuildContext root, String title) {
    BuildContext? found;
    void visit(Element element) {
      if (found != null) return;
      final widget = element.widget;
      if (widget is ListTile &&
          widget.title is Text &&
          (widget.title! as Text).data == title) {
        found = element;
        return;
      }
      element.visitChildElements(visit);
    }

    root.visitChildElements(visit);
    return found;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_controller);
}
