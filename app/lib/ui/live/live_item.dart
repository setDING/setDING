import 'package:chordpro/chordpro.dart' as cp show ChordNotation, Key;

import '../../data/database.dart';
import '../../l10n/generated/app_localizations.dart';
import '../sets/set_item_label.dart';
import '../widgets/dialogs.dart';
import '../widgets/key_picker.dart';

/// One entry of the live sequence.
class LiveItem {
  const LiveItem.song(
    SongEntry this.song, {
    this.arrangement,
    this.setTranspose = 0,
    this.setSequence,
    this.setItemId,
    this.attachmentId,
    this.temporaryTranspose,
    this.setPosition,
  }) : type = SetItemType.song,
       icon = null,
       label = null,
       details = null,
       markerItemId = null;

  const LiveItem.marker(
    this.icon,
    this.label, {
    this.details,
    this.markerItemId,
    this.setPosition,
  }) : type = SetItemType.marker,
       song = null,
       arrangement = null,
       setTranspose = 0,
       setSequence = null,
       setItemId = null,
       attachmentId = null,
       temporaryTranspose = null;

  final SetItemType type;
  final SongEntry? song;

  /// The band's arrangement of the song (ADR-0025): key, sequence and tempo
  /// between the song and the set item. For a single song only its
  /// sequence (#552).
  final BandArrangement? arrangement;

  /// The band's key as semitones relative to the song.
  int get bandTranspose => arrangement?.transpose ?? 0;

  /// Transposition from the set item (layer 2, ADR-0006).
  final int setTranspose;

  /// A key for now in place of the set's (#1602), as a transposition
  /// relative to the band's key like [setTranspose]: chosen in live mode by
  /// someone who may not edit the set, on this device only, never stored;
  /// gone when live mode is left. Null: the set's key.
  final int? temporaryTranspose;

  /// The transposition on top of the band's key the item is played with
  /// here: the temporary one, otherwise the set's.
  int get playedSetTranspose => temporaryTranspose ?? setTranspose;

  /// Says on the stage that the key is one for now and names the set's,
  /// e.g. "temporary (set: D)"; null when the item is played in the key of
  /// the set.
  String? temporaryKeyNote(AppLocalizations l10n, cp.ChordNotation notation) {
    if (temporaryTranspose == null) return null;
    final inSet = bandTranspose + setTranspose;
    final key = cp.Key.tryParse(song?.songKey ?? '');
    return l10n.liveKeyTemporary(
      key == null
          ? formatSemitones(normalizeSemitones(inSet))
          : key.transpose(inSet).format(notation),
    );
  }

  /// Semitones to the song as played, with the [personal] transposition of
  /// the person's overlay. In a set the band's and the set's key win and
  /// the personal key is ignored, so a personal key does not add to the
  /// band's key (#1406); the personal capo still applies. A single song
  /// keeps its own key and the personal one (ADR-0025, #552).
  int transposeWith(int personal) =>
      setItemId != null ? bandTranspose + playedSetTranspose : personal;

  /// Song sequence from the set item (layer 2, ADR-0006).
  final String? setSequence;

  /// The set item this entry comes from; null when a single song is played.
  /// Songs only: a marker's is [markerItemId], so that a set item here
  /// always means a song of a set.
  final String? setItemId;

  /// The set item of a marker, for storing the set's order (#1732).
  final String? markerItemId;

  /// The set item of a song or a marker, whichever this is.
  String? get itemId => setItemId ?? markerItemId;

  /// Where the item stands in the set's order as loaded (#1732): an order
  /// changed for now in live mode by someone who may not edit the set
  /// differs from it, and [inSetOrder] puts it back. Null for a single
  /// song.
  final int? setPosition;

  /// A PDF attachment to show instead of the personal live view choice,
  /// when an attachment is opened from the song screen (#507). The choice
  /// itself is not changed.
  final String? attachmentId;
  final String? label;

  /// Longer notes of a marker to read on stage (ADR-0087). Never part of
  /// the projection, which shows [title] only.
  final String? details;

  /// Key of a marker's icon (ADR-0047).
  final String? icon;

  LiveItem withSetTranspose(int value) => _song(setTranspose: value);

  /// The item with the key [value] for now (#1602), or with null with the
  /// set's key again.
  LiveItem withTemporaryKey(int? value) =>
      _song(temporaryTranspose: () => value);

  /// The item after the band's key changed (#1592): with the band's
  /// [arrangement] now and the set's transposition [setTranspose].
  LiveItem withBandKey(BandArrangement? arrangement, {int? setTranspose}) =>
      _song(arrangement: () => arrangement, setTranspose: setTranspose);

  /// The item at [position] of the set's order (#1732), after someone who
  /// may edit the set moved it.
  LiveItem withSetPosition(int position) => song == null
      ? LiveItem.marker(
          icon,
          label,
          details: details,
          markerItemId: markerItemId,
          setPosition: position,
        )
      : _song(setPosition: position);

  /// The item once it is no longer in the set and only stays on stage until
  /// the next turn (ADR-0089).
  LiveItem withoutSetPosition() => song == null
      ? LiveItem.marker(
          icon,
          label,
          details: details,
          markerItemId: markerItemId,
        )
      : LiveItem.song(
          song!,
          arrangement: arrangement,
          setTranspose: setTranspose,
          setSequence: setSequence,
          setItemId: setItemId,
          attachmentId: attachmentId,
          temporaryTranspose: temporaryTranspose,
        );

  LiveItem _song({
    BandArrangement? Function()? arrangement,
    int? setTranspose,
    int? Function()? temporaryTranspose,
    int? setPosition,
  }) => LiveItem.song(
    song!,
    arrangement: arrangement == null ? this.arrangement : arrangement(),
    setTranspose: setTranspose ?? this.setTranspose,
    setSequence: setSequence,
    setItemId: setItemId,
    attachmentId: attachmentId,
    temporaryTranspose: temporaryTranspose == null
        ? this.temporaryTranspose
        : temporaryTranspose(),
    setPosition: setPosition ?? this.setPosition,
  );

  /// The song title, or the name of a marker: its own text, otherwise its
  /// icon's name in the current language (#289, ADR-0047).
  String title(AppLocalizations l10n) => song == null
      ? markerTitle(l10n, icon, label)
      : (song!.title.isEmpty ? l10n.untitled : song!.title);
}
