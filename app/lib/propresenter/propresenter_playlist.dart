import 'package:uuid/uuid.dart';

import '../data/database.dart' show SetlistEntry;
import '../data/set_dates.dart';
import '../data/text.dart';
import 'propresenter_client.dart';

const _uuid = Uuid();

/// An entry of a set on its way to a ProPresenter playlist.
class PlaylistEntry {
  /// A song with the [presentation] found for it, null if there is none.
  const PlaylistEntry.song(this.name, this.presentation) : isSong = true;

  /// A marker of the set.
  const PlaylistEntry.marker(this.name) : isSong = false, presentation = null;

  final String name;
  final bool isSong;
  final ProPresenterItem? presentation;
}

String _normalized(String title) =>
    foldForSort(title)
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .trim();

/// The presentation for the song [title]: one with the same name, ignoring
/// case, accents and punctuation, otherwise the only one whose name starts
/// with the title (`Amazing Grace (John Newton)`).
ProPresenterItem? findPresentation(
  String title,
  List<ProPresenterItem> presentations,
) {
  final wanted = _normalized(title);
  if (wanted.isEmpty) return null;
  ProPresenterItem? longer;
  var count = 0;
  for (final p in presentations) {
    final name = _normalized(p.name);
    if (name == wanted) return p;
    if (name.startsWith('$wanted ')) {
      longer = p;
      count++;
    }
  }
  return count == 1 ? longer : null;
}

/// The placeholders of [playlistName]: year (4 or 2 digits), month and day of
/// the set, and its name.
const playlistNamePlaceholders = ['{yyyy}', '{yy}', '{mm}', '{dd}', '{name}'];

/// The name of the playlist for the set [setName] on [date] by [pattern]
/// (#1858), e.g. `{yyyy}-{mm}-{dd}-{name}`. A set without a date keeps its own
/// name when the pattern has a date. Null for an empty pattern.
String? playlistName(String pattern, String setName, DateTime? date) {
  if (pattern.trim().isEmpty) return null;
  var dateMissing = false;
  String part(int? value, int width) {
    if (value == null) dateMissing = true;
    return '${value ?? ''}'.padLeft(width, '0');
  }

  // In one pass, so a set name with braces is not replaced again.
  final name = pattern.replaceAllMapped(
    RegExp(r'\{(yyyy|yy|mm|dd|name)\}', caseSensitive: false),
    (m) => switch (m[1]!.toLowerCase()) {
      'yyyy' => part(date?.year, 4),
      'yy' => part(date == null ? null : date.year % 100, 2),
      'mm' => part(date?.month, 2),
      'dd' => part(date?.day, 2),
      _ => setName,
    },
  );
  return dateMissing ? setName : name.trim();
}

/// The name of the playlist for [set] by [pattern]; of several dates the next
/// one counts. Null for an empty pattern.
String? setPlaylistName(String pattern, SetlistEntry set) => playlistName(
  pattern,
  set.name,
  set.nextDate(DateTime.now()) ?? set.lastDate,
);

/// How an entry is written as a playlist item.
enum PlaylistItemKind {
  header,

  /// With the presentation's UUID as the item's ID, the example of the API
  /// description.
  presentation,

  /// The same with `presentation_info` and `target_uuid`, as the schema
  /// describes it; it names the arrangement.
  presentationInfo,
  placeholder,
}

/// The item [name] for a playlist. A header or placeholder gets a UUID of its
/// own, as ProPresenter refuses one without (#1856). [info] is the
/// `presentation_info` of a stored item, to send its arrangement again.
Map<String, Object?> playlistItem(
  PlaylistItemKind kind,
  String name,
  int index, {
  String? presentation,
  Map<String, Object?>? info,
}) => {
  'id': {'uuid': presentation ?? _uuid.v4(), 'name': name, 'index': index},
  'type': switch (kind) {
    PlaylistItemKind.header => 'header',
    PlaylistItemKind.placeholder => 'placeholder',
    _ => 'presentation',
  },
  'is_hidden': false,
  'is_pco': false,
  if (kind == PlaylistItemKind.header)
    'header_color': {'red': 0, 'green': 0.54, 'blue': 0.87, 'alpha': 1},
  if (kind == PlaylistItemKind.presentationInfo) ...{
    'presentation_info': {
      'arrangement_name': '',
      ...?info,
      'presentation_uuid': presentation,
    },
    'target_uuid': presentation,
  },
};

/// What ProPresenter accepted in [runPlaylistTest].
class PlaylistTestResult {
  const PlaylistTestResult({
    required this.playlistName,
    required this.accepted,
    required this.total,
    required this.stored,
  });

  final String playlistName;

  /// Per kind tried whether ProPresenter stored it.
  final Map<PlaylistItemKind, bool> accepted;

  /// Entries of the set and how many of them the playlist has.
  final int total;
  final int stored;

  bool get complete => total > 0 && total == stored;
}

/// Tries every kind of playlist item on its own in a **new** playlist, then
/// fills that playlist with [entries] in the kinds ProPresenter accepted. A
/// song without a presentation becomes a placeholder, or a header where
/// placeholders are refused. Refused entries are left out, as one bad item
/// makes ProPresenter refuse the whole list (#1856). Throws
/// [ProPresenterException] when the playlist cannot be created or read.
Future<PlaylistTestResult> runPlaylistTest(
  ProPresenterClient client,
  String playlistName,
  List<PlaylistEntry> entries,
) async {
  final found = entries.map((e) => e.presentation).nonNulls.firstOrNull;
  if (found != null) {
    try {
      await client.presentation(found.uuid);
    } on ProPresenterException {
      // Only for information, already in the log.
    }
  }

  final uuid = await client.createPlaylist(playlistName);

  /// The arrangement ProPresenter gave the presentation it stored.
  Map<String, Object?>? info;

  /// How many of [items] the playlist has afterwards, by type: an item can
  /// also be dropped without an error.
  Future<int> store(List<Map<String, Object?>> items) async {
    final stored = await _store(client, uuid, items);
    if (stored == null) return 0;
    var same = 0;
    for (var i = 0; i < items.length && i < stored.length; i++) {
      if (stored[i]['type'] == items[i]['type']) same++;
      if (stored[i]['presentation_info'] case final Map<Object?, Object?> i) {
        info ??= i.cast<String, Object?>();
      }
    }
    return same;
  }

  final accepted = <PlaylistItemKind, bool>{};
  for (final kind in PlaylistItemKind.values) {
    final needsSong =
        kind == PlaylistItemKind.presentation ||
        kind == PlaylistItemKind.presentationInfo;
    if (needsSong && found == null) continue;
    // Empty in between, so an item left from the last kind does not count.
    await store(const []);
    accepted[kind] =
        await store([
          playlistItem(
            kind,
            needsSong ? found!.name : 'setDING ${kind.name}',
            0,
            presentation: needsSong ? found!.uuid : null,
            info: info,
          ),
        ]) ==
        1;
  }

  bool ok(PlaylistItemKind kind) => accepted[kind] ?? false;
  // With both refused, the song tried may be the bad one: try the others.
  final song =
      !ok(PlaylistItemKind.presentation) &&
          ok(PlaylistItemKind.presentationInfo)
      ? PlaylistItemKind.presentationInfo
      : PlaylistItemKind.presentation;
  final missing = ok(PlaylistItemKind.placeholder)
      ? PlaylistItemKind.placeholder
      : ok(PlaylistItemKind.header)
      ? PlaylistItemKind.header
      : null;
  final items = <Map<String, Object?>>[];
  for (final e in entries) {
    final presentation = e.presentation;
    final kind = !e.isSong
        ? (ok(PlaylistItemKind.header) ? PlaylistItemKind.header : null)
        : presentation != null
        ? song
        : missing;
    if (kind == null) continue;
    items.add(
      playlistItem(
        kind,
        e.name,
        items.length,
        presentation: kind == song ? presentation?.uuid : null,
      ),
    );
  }
  final stored = await _fill(client, uuid, items);
  return PlaylistTestResult(
    playlistName: playlistName,
    accepted: accepted,
    total: entries.length,
    stored: stored.length,
  );
}

/// Replaces the contents of the playlist [uuid] with [items] and returns what
/// it has afterwards, null when ProPresenter refused them.
Future<List<Map<String, Object?>>?> _store(
  ProPresenterClient client,
  String uuid,
  List<Map<String, Object?>> items,
) async {
  try {
    await client.setPlaylist(uuid, items);
  } on ProPresenterException catch (e) {
    // Refused; without any answer there is no point in going on.
    if (e.status == null) rethrow;
    return null;
  }
  return client.playlist(uuid);
}

/// Fills the playlist [uuid] with [items] and leaves out those ProPresenter
/// refuses. Returns the stored items by their position in [items].
Future<Map<int, Map<String, Object?>>> _fill(
  ProPresenterClient client,
  String uuid,
  List<Map<String, Object?>> items,
) async {
  Future<List<Map<String, Object?>>?> storeAll(List<int> positions) async {
    final stored = await _store(client, uuid, [
      for (final (index, position) in positions.indexed)
        {
          ...items[position],
          'id': {
            ...items[position]['id']! as Map<String, Object?>,
            'index': index,
          },
        },
    ]);
    if (stored == null || stored.length != positions.length) return null;
    for (final (index, position) in positions.indexed) {
      if (stored[index]['type'] != items[position]['type']) return null;
    }
    return stored;
  }

  var kept = [for (var i = 0; i < items.length; i++) i];
  var stored = await storeAll(kept);
  if (stored == null) {
    // One by one, so that a single bad item does not keep the others out.
    kept = [];
    for (var i = 0; i < items.length; i++) {
      if (await storeAll([...kept, i]) != null) kept.add(i);
    }
    // Once more, as the last attempt may have been refused.
    stored = await storeAll(kept);
  }
  return {
    if (stored != null)
      for (final (index, position) in kept.indexed) position: stored[index],
  };
}

/// What became of an entry of a set in ProPresenter.
enum ExportedAs {
  /// A song with its presentation, or a marker as a header.
  itself,

  /// A song without a presentation: a placeholder with its title, or a
  /// header where ProPresenter refuses placeholders.
  placeholder,

  /// Left out, as ProPresenter refused it.
  refused,
}

/// The playlist [exportPlaylist] created: every entry in order with what
/// became of it.
class PlaylistExport {
  const PlaylistExport({required this.playlistName, required this.entries});

  final String playlistName;
  final List<(PlaylistEntry, ExportedAs)> entries;

  int get stored => entries.where((e) => e.$2 != ExportedAs.refused).length;

  /// The entries someone has to look at in ProPresenter.
  Iterable<(PlaylistEntry, ExportedAs)> get attention =>
      entries.where((e) => e.$2 != ExportedAs.itself);
}

/// Creates a **new** playlist with [entries] in ProPresenter (ADR-0086).
/// Entries ProPresenter refuses are left out, as a partly filled playlist
/// still saves most of the work. Throws [ProPresenterException] when the
/// playlist cannot be created or ProPresenter stops answering.
Future<PlaylistExport> exportPlaylist(
  ProPresenterClient client,
  String playlistName,
  List<PlaylistEntry> entries,
) async {
  bool missing(PlaylistEntry e) => e.isSong && e.presentation == null;

  List<Map<String, Object?>> items(PlaylistItemKind forMissing) => [
    for (final (i, e) in entries.indexed)
      playlistItem(
        !e.isSong
            ? PlaylistItemKind.header
            : missing(e)
            ? forMissing
            : PlaylistItemKind.presentation,
        e.name,
        i,
        presentation: e.presentation?.uuid,
      ),
  ];

  final uuid = await client.createPlaylist(playlistName);
  var stored = await _fill(client, uuid, items(PlaylistItemKind.placeholder));
  final lost = entries.indexed.any(
    (e) => missing(e.$2) && !stored.containsKey(e.$1),
  );
  if (lost) {
    stored = await _fill(client, uuid, items(PlaylistItemKind.header));
  }
  return PlaylistExport(
    playlistName: playlistName,
    entries: [
      for (final (i, e) in entries.indexed)
        (
          e,
          !stored.containsKey(i)
              ? ExportedAs.refused
              : missing(e)
              ? ExportedAs.placeholder
              : ExportedAs.itself,
        ),
    ],
  );
}

/// How an item names the arrangement it wants.
enum ArrangementWay { nameAndUuid, uuid, name }

/// What became of an arrangement sent in [runArrangementTest].
class ArrangementCheck {
  const ArrangementCheck({
    required this.song,
    required this.arrangement,
    required this.isDefault,
    required this.kept,
  });

  final String song;
  final String arrangement;

  /// ProPresenter chooses this one without being asked, so it proves nothing.
  final bool isDefault;

  /// The playlist has the song with this arrangement.
  final bool kept;
}

/// What [runArrangementTest] found out.
class ArrangementTestResult {
  const ArrangementTestResult({
    required this.playlistName,
    required this.ways,
    required this.checks,
  });

  final String playlistName;

  /// Per way whether ProPresenter took an arrangement other than its own;
  /// empty when no song has another one.
  final Map<ArrangementWay, bool> ways;
  final List<ArrangementCheck> checks;
}

/// Tests whether a song can get another arrangement than the one ProPresenter
/// chooses itself (ADR-0086, #1992). Tries every [ArrangementWay] with the
/// first such arrangement, then leaves a **new** playlist with every song once
/// per arrangement, to be looked at in ProPresenter: the API may repeat an
/// arrangement it does not use. Null, without a playlist, when no song of
/// [entries] has an arrangement.
Future<ArrangementTestResult?> runArrangementTest(
  ProPresenterClient client,
  String playlistName,
  List<PlaylistEntry> entries,
) async {
  final songs = <(ProPresenterItem, List<ProPresenterArrangement>)>[];
  final seen = <String>{};
  for (final song in entries.map((e) => e.presentation).nonNulls) {
    if (!seen.add(song.uuid)) continue;
    client.onLog?.call('${song.name}:');
    try {
      final found = await client.presentation(song.uuid);
      if (found.arrangements.isNotEmpty) songs.add((song, found.arrangements));
    } on ProPresenterException catch (e) {
      // One unreadable presentation does not end the test.
      if (e.status == null) rethrow;
    }
  }
  if (songs.isEmpty) return null;

  final uuid = await client.createPlaylist(playlistName);
  // First without an arrangement, to learn the ones ProPresenter chooses.
  final defaults = await _fill(client, uuid, [
    for (final (i, (song, _)) in songs.indexed)
      playlistItem(
        PlaylistItemKind.presentation,
        song.name,
        i,
        presentation: song.uuid,
      ),
  ]);

  final wanted = [
    for (final (i, (song, arrangements)) in songs.indexed)
      for (final a in arrangements)
        (song: song, arrangement: a, isDefault: _has(defaults[i], a)),
  ];

  Map<String, Object?> item(
    ({
      ProPresenterItem song,
      ProPresenterArrangement arrangement,
      bool isDefault,
    })
    w,
    ArrangementWay way,
    int index,
  ) => playlistItem(
    PlaylistItemKind.presentationInfo,
    '${w.song.name} – ${w.arrangement.name}',
    index,
    presentation: w.song.uuid,
    info: {
      // Always there, as ProPresenter refuses an item without (#1856).
      'arrangement_name': way == ArrangementWay.uuid ? '' : w.arrangement.name,
      if (way != ArrangementWay.name) 'arrangement_uuid': w.arrangement.uuid,
    },
  );

  final ways = <ArrangementWay, bool>{};
  final other = wanted.where((w) => !w.isDefault).firstOrNull;
  if (other != null) {
    for (final way in ArrangementWay.values) {
      // Empty in between, so an item left from the last way does not count.
      await _store(client, uuid, const []);
      final stored = await _store(client, uuid, [item(other, way, 0)]);
      ways[way] = _has(stored?.firstOrNull, other.arrangement);
      client.onLog?.call('  ${way.name}: ${ways[way]! ? 'kept' : 'not kept'}');
    }
  }
  final best = ArrangementWay.values.firstWhere(
    (w) => ways[w] ?? false,
    orElse: () => ArrangementWay.nameAndUuid,
  );
  final stored = await _fill(client, uuid, [
    for (final (i, w) in wanted.indexed) item(w, best, i),
  ]);
  final checks = [
    for (final (i, w) in wanted.indexed)
      ArrangementCheck(
        song: w.song.name,
        arrangement: w.arrangement.name,
        isDefault: w.isDefault,
        kept: _has(stored[i], w.arrangement),
      ),
  ];
  for (final (i, c) in checks.indexed) {
    // The answer in the log is cut off, so each arrangement gets a line.
    client.onLog?.call(
      '  ${c.song} – ${c.arrangement}${c.isDefault ? ' (default)' : ''}: '
      '${c.kept ? 'kept' : 'not kept'}, '
      'stored ${stored[i]?['presentation_info']}',
    );
  }
  return ArrangementTestResult(
    playlistName: playlistName,
    ways: ways,
    checks: checks,
  );
}

/// Whether the stored [item] has the arrangement [a]. By its UUID: a name
/// alone may be repeated without being used.
bool _has(Map<String, Object?>? item, ProPresenterArrangement a) {
  final info = item?['presentation_info'];
  final uuid = info is Map ? info['arrangement_uuid'] : null;
  return uuid is String && uuid.toLowerCase() == a.uuid.toLowerCase();
}
