/// Band arrangements, sets, their lineups and items as a sync backend
/// delivers them.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/database.dart' show PlayedValues, SetItemEntry, SetItemType;
import '../data/json_values.dart';
import '../data/marker_icons.dart';

/// A band arrangement as stored on the server (ADR-0025).
@immutable
class RemoteArrangement {
  const RemoteArrangement({
    required this.id,
    required this.bandId,
    required this.songId,
    this.transpose = 0,
    this.sequence,
    this.tempo,
    this.revision = 0,
    this.deleted = false,
    this.updatedBy,
  });

  final String id;
  final String bandId;
  final String songId;
  final int transpose;
  final String? sequence;
  final int? tempo;
  final int revision;
  final bool deleted;

  /// Last editor (ADR-0045); set by the server, never sent.
  final String? updatedBy;
}

/// A set as stored on the server: its items as one JSON array
/// (ADR-0015), each `{id, type, song, transpose, sequence, note}`.
@immutable
class RemoteSet {
  const RemoteSet({
    required this.id,
    required this.bandId,
    required this.name,
    this.gigDate,
    this.extraDates = const [],
    this.venue,
    this.origin,
    this.items = const [],
    this.revision = 0,
    this.deleted = false,
    this.deletedAt,
    this.purged = false,
    this.updatedBy,
    this.lineup = const [],
    this.lineupContacts = const [],
    this.lineupCustom = false,
  });

  final String id;
  final String bandId;
  final String name;
  final DateTime? gigDate;

  /// The further dates after [gigDate] (ADR-0088, #1840).
  final List<DateTime> extraDates;
  final String? venue;

  /// The people who play the set (user IDs) when [lineupCustom] is set;
  /// otherwise the whole band (ADR-0061).
  final List<String> lineup;

  /// The people without an account in the lineup (contact IDs, ADR-0064)
  /// when [lineupCustom] is set.
  final List<String> lineupContacts;
  final bool lineupCustom;

  /// The set this one was imported from (ADR-0043 §1b).
  final String? origin;
  final List<RemoteSetItem> items;
  final int revision;
  final bool deleted;

  /// When it was deleted, for the trash (ADR-0043): sent with a deletion
  /// (it may have happened offline), set by the server otherwise.
  final DateTime? deletedAt;

  /// Content purged by the server 30 days after the deletion (ADR-0043),
  /// or deleted permanently from the trash (#866): sent with a deleted
  /// record, the server then clears its content.
  final bool purged;

  /// Last editor (ADR-0045); set by the server, never sent.
  final String? updatedBy;
}

/// The sets the signed-in user plays as a substitute (ADR-0061), from
/// `GET /api/setding/lineup`: always the complete state, which replaces
/// what the device has.
@immutable
class RemoteLineup {
  const RemoteLineup({
    this.sets = const [],
    this.bands = const [],
    this.arrangements = const [],
  });

  final List<RemoteSet> sets;

  /// The bands of [sets]: only their names, never their members.
  final List<({String id, String name, String organizationId})> bands;

  /// The band arrangements of the songs in [sets].
  final List<RemoteArrangement> arrangements;
}

/// An item of a set as stored on the server: one entry of the JSON array
/// `setlists.items` (ADR-0015).
@immutable
class RemoteSetItem {
  const RemoteSetItem({
    required this.id,
    required this.type,
    this.songId,
    this.transpose = 0,
    this.sequence,
    this.note,
    this.icon,
    this.details,
    this.played,
    this.extra = const {},
  });

  /// Reads an entry; every type other than `song` is a marker, which gets
  /// an icon from its type when an older app wrote it (ADR-0047). Fields
  /// this version does not know are kept in [extra] (ADR-0046).
  factory RemoteSetItem.fromJson(Map<String, dynamic> json) {
    final kind = readItemType(json['type'], json['icon']);
    return RemoteSetItem(
      id: textOrNull(json['id']) ?? '',
      type: kind.type,
      icon: kind.icon,
      songId: textOrNull(json['song']),
      transpose: intOrNull(json['transpose']) ?? 0,
      sequence: textOrNull(json['sequence']),
      note: textOrNull(json['note']),
      details: switch (json['details']) {
        final String details
            when kind.type == SetItemType.marker && details.isNotEmpty =>
          details,
        _ => null,
      },
      played: switch (json['played']) {
        final Map<String, dynamic> played => PlayedValues.fromJson(played),
        _ => null,
      },
      extra: {
        for (final e in json.entries)
          if (!_knownFields.contains(e.key)) e.key: e.value,
      },
    );
  }

  /// An item of the local database; a "song missing" item keeps the
  /// server's song ID (#1267).
  factory RemoteSetItem.fromEntry(SetItemEntry i) => RemoteSetItem(
    id: i.id,
    type: i.type,
    songId: i.songId ?? i.missingSongId,
    transpose: i.transpose,
    sequence: i.sequence,
    note: i.note,
    icon: i.type == SetItemType.marker ? i.icon : null,
    details: i.type == SetItemType.marker ? i.details : null,
    played: i.played,
    extra: decodeExtra(i.extra),
  );

  static const _knownFields = {
    'id',
    'type',
    'song',
    'transpose',
    'sequence',
    'note',
    'icon',
    'details',
    'played',
  };

  /// Empty when the server sent none (older clients); a new ID is used.
  final String id;
  final SetItemType type;
  final String? songId;
  final int transpose;
  final String? sequence;
  final String? note;

  /// Key of a marker's icon (ADR-0047); null for songs.
  final String? icon;

  /// Longer notes of a marker (ADR-0087); null when it has none.
  final String? details;

  /// How the song was played, frozen on the gig day (ADR-0046).
  final PlayedValues? played;

  /// Fields of newer clients, sent back unchanged.
  final Map<String, dynamic> extra;

  /// The local form of [extra]: null when there are none.
  String? get extraJson => extra.isEmpty ? null : jsonEncode(extra);

  /// Reads the local form of [extra]; a value that cannot be read is empty.
  static Map<String, dynamic> decodeExtra(String? json) {
    if (json == null) return const {};
    try {
      final value = jsonDecode(json);
      return value is Map<String, dynamic> ? value : const {};
    } on FormatException {
      return const {};
    }
  }

  /// The JSON form, without default values; the known fields win over
  /// [extra]. A marker without [details] sends them empty: the server takes
  /// a missing field for an older app and keeps the stored notes (ADR-0087).
  Map<String, dynamic> toJson() => {
    ...extra,
    'id': id,
    'type': writeItemType(type, icon),
    'song': ?songId,
    if (transpose != 0) 'transpose': transpose,
    'sequence': ?sequence,
    'note': ?note,
    'icon': ?icon,
    if (type == SetItemType.marker) 'details': details ?? '',
    if (played case final played? when !played.isEmpty)
      'played': played.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is RemoteSetItem &&
      other.id == id &&
      other.type == type &&
      other.songId == songId &&
      other.transpose == transpose &&
      other.sequence == sequence &&
      other.note == note &&
      other.icon == icon &&
      other.details == details &&
      other.played == played &&
      mapEquals(other.extra, extra);

  @override
  int get hashCode => Object.hash(
    id,
    type,
    songId,
    transpose,
    sequence,
    note,
    icon,
    details,
    played,
    extra.length,
  );
}
