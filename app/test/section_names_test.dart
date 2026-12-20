import 'package:chordpro/chordpro.dart' show sequenceAbbreviations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/ui/songs/editor_toolbar.dart';

/// Song section names (Verse, Chorus, Bridge, …) are musician terminology
/// and stay English in every UI language (#533). The editor also writes
/// them into the shared ChordPro text as labels, which must never be
/// localized (ADR-0008).
void main() {
  final de = lookupAppLocalizations(const Locale('de'));
  final en = lookupAppLocalizations(const Locale('en'));

  List<String> names(AppLocalizations l) => [
    l.sectionVerse,
    l.sectionChorus,
    l.sectionBridge,
    l.sectionTab,
    l.sectionGrid,
    l.sectionIntro,
    l.sectionPreChorus,
    l.sectionPostChorus,
    l.sectionInterlude,
    l.sectionInstrumental,
    l.sectionSolo,
    l.sectionTag,
    l.sectionOutro,
    l.sectionEnding,
    l.sectionTurnaround,
    l.sectionVamp,
    l.sectionRefrain,
    l.sectionBreakdown,
    l.songDisplayTypeIntro,
    l.songDisplayTypeVerse,
    l.songDisplayTypePreChorus,
    l.songDisplayTypeChorus,
    l.songDisplayTypeBridge,
    l.songDisplayTypeInterlude,
    l.songDisplayTypeOutro,
  ];

  test('section names are the same in every UI language', () {
    expect(names(de), names(en));
    for (final locale in AppLocalizations.supportedLocales) {
      expect(
        names(lookupAppLocalizations(locale)),
        names(en),
        reason: '$locale',
      );
    }
  });

  test('the sequence legend uses the English section names', () {
    expect(de.sequenceAbbreviations, contains('V Verse'));
    expect(de.sequenceAbbreviations, contains('C Chorus'));
    expect(de.sequenceAbbreviations, contains('Inter Interlude'));
  });

  // #1377: the legend names every code setDING writes, in every language.
  test('the sequence legend lists every part code', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final legend = lookupAppLocalizations(locale).sequenceAbbreviations;
      final words = legend.split(RegExp(r'[\s·]+')).toSet();
      for (final code in sequenceAbbreviations.values) {
        expect(words, contains(code), reason: '$locale: $code');
      }
      for (final old in ['I', 'PC', 'PoC', 'Int', 'T', 'O']) {
        expect(words, isNot(contains(old)), reason: '$locale: $old');
      }
    }
  });

  test('the German editor inserts English section labels', () {
    final snippets = EditorSnippets(de);
    Iterable<String> texts(EditorSnippetGroup group) sync* {
      for (final item in group.items) {
        if (item is EditorSnippet) yield item.before;
        if (item is EditorSnippetGroup) yield* texts(item);
      }
    }

    final inserted = [
      ...texts(snippets.sections),
      ...texts(snippets.insert),
    ].join();
    for (final german in ['Strophe', 'Zwischenspiel', 'Schluss', 'Raster']) {
      expect(inserted, isNot(contains(german)));
    }
    expect(inserted, contains('Interlude'));
  });
}
