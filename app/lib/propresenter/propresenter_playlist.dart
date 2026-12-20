import 'package:uuid/uuid.dart';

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
      final groups = await client.groups(found.uuid);
      client.onLog?.call('  groups: ${groups.join(', ')}');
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
    try {
      await client.setPlaylist(uuid, items);
    } on ProPresenterException catch (e) {
      // Refused; without any answer there is no point in going on.
      if (e.status == null) rethrow;
      return 0;
    }
    final stored = await client.playlist(uuid);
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
  var stored = await store(items);
  if (stored < items.length) {
    // One by one, so that a single bad item does not keep the others out.
    final kept = <Map<String, Object?>>[];
    for (final item in items) {
      final id = item['id']! as Map<String, Object?>;
      final next = [
        ...kept,
        {
          ...item,
          'id': {...id, 'index': kept.length},
        },
      ];
      if (await store(next) == next.length) kept.add(next.last);
    }
    // Once more, as the last attempt may have been refused.
    stored = await store(kept);
  }
  return PlaylistTestResult(
    playlistName: playlistName,
    accepted: accepted,
    total: entries.length,
    stored: stored,
  );
}
