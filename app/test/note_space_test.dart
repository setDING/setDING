import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/database.dart';
import 'package:setding/settings/settings.dart';

/// The space for notes below the sequence in live mode: its sizes, the
/// personal default and the choice of a song (ADR-0082, #1714).
void main() {
  SongOverlay overlay({NoteSpace? noteSpace}) => SongOverlay(
    ownerId: 'local',
    songId: 's1',
    transpose: 0,
    capo: 0,
    fontScale: 1,
    hideAnnotations: false,
    revision: 0,
    noteSpace: noteSpace,
  );

  test('sizes are 0, 2 and 4 line heights', () {
    expect(NoteSpace.values.map((s) => s.lines), [0, 2, 4]);
  });

  test('the default is none, so nothing changes without a choice', () {
    expect(const AppSettings().noteSpace, NoteSpace.none);
    expect(overlay().noteSpaceOn(const AppSettings()), NoteSpace.none);
  });

  test('a song without its own choice follows the personal setting', () {
    const settings = AppSettings(noteSpace: NoteSpace.small);
    expect(overlay().noteSpaceOn(settings), NoteSpace.small);
  });

  test('the choice of a song wins over the setting, none included', () {
    const settings = AppSettings(noteSpace: NoteSpace.large);
    expect(
      overlay(noteSpace: NoteSpace.none).noteSpaceOn(settings),
      NoteSpace.none,
    );
    expect(
      overlay()
          .copyWith(noteSpace: const Value(NoteSpace.small))
          .noteSpaceOn(settings),
      NoteSpace.small,
    );
  });

  test('the setting is stored by name; unknown values are the default', () {
    final json = const AppSettings(noteSpace: NoteSpace.large).toJson();
    expect(json['noteSpace'], 'large');
    expect(AppSettings.fromJson(json).noteSpace, NoteSpace.large);
    expect(
      AppSettings.fromJson({...json, 'noteSpace': 'huge'}).noteSpace,
      NoteSpace.none,
    );
    expect(
      AppSettings.fromJson({...json}..remove('noteSpace')).noteSpace,
      NoteSpace.none,
    );
  });
}
