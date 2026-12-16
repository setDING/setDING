import '../data/text.dart';
import 'propresenter_client.dart';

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

/// How an entry is written as a playlist item.
enum PlaylistItemKind {
  header,

  /// With the presentation's UUID as the item's ID, the example of the API
  /// description.
  presentation,

  /// The same with `presentation_info` and `target_uuid`, as the schema
  /// describes it.
  presentationInfo,
  placeholder,
}

Map<String, Object?> playlistItem(
  PlaylistItemKind kind,
  String name,
  int index, {
  String? presentation,
}) => {
  'id': {'uuid': presentation, 'name': name, 'index': index},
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
    'presentation_info': {'presentation_uuid': presentation},
    'target_uuid': presentation,
  },
};

/// What ProPresenter accepted in [runPlaylistTest].
class PlaylistTestResult {
  const PlaylistTestResult({
    required this.playlistName,
    required this.accepted,
    required this.sent,
    required this.stored,
  });

  final String playlistName;

  /// Per kind tried whether ProPresenter stored it.
  final Map<PlaylistItemKind, bool> accepted;

  /// Items sent last and how many of them the playlist has.
  final int sent;
  final int stored;

  bool get complete => sent > 0 && sent == stored;
}

/// Tries every kind of playlist item on its own in a **new** playlist, then
/// fills that playlist with [entries] in the kinds ProPresenter accepted. A
/// song without a presentation becomes a placeholder, or a header where
/// placeholders are refused. Throws [ProPresenterException] when the
/// playlist cannot be created or read.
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

  /// Whether the playlist has exactly the types of [items] afterwards: an
  /// item can also be dropped without an error.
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
          ),
        ]) ==
        1;
  }

  bool ok(PlaylistItemKind kind) => accepted[kind] ?? false;
  final song = ok(PlaylistItemKind.presentation)
      ? PlaylistItemKind.presentation
      : ok(PlaylistItemKind.presentationInfo)
      ? PlaylistItemKind.presentationInfo
      : null;
  final missing = ok(PlaylistItemKind.placeholder)
      ? PlaylistItemKind.placeholder
      : PlaylistItemKind.header;
  final items = <Map<String, Object?>>[];
  for (final e in entries) {
    final presentation = e.presentation;
    final kind = !e.isSong
        ? PlaylistItemKind.header
        : presentation != null && song != null
        ? song
        : missing;
    items.add(
      playlistItem(
        kind,
        e.name,
        items.length,
        presentation: kind == song ? presentation?.uuid : null,
      ),
    );
  }
  return PlaylistTestResult(
    playlistName: playlistName,
    accepted: accepted,
    sent: items.length,
    stored: await store(items),
  );
}
