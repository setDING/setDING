import 'set_dates.dart';

import 'dart:convert';

import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter/foundation.dart';

import 'database.dart';
import 'json_values.dart';
import 'marker_icons.dart';

// The sets of the other bands of the organization, read-only (ADR-0081):
// what the route `GET /api/setding/org-sets` returned at the last sync,
// stored per account and replaced as a whole.

/// An item of a set of another band: a song with its set-specific values,
/// or a marker (ADR-0047). Song items carry no note (ADR-0081 §2).
@immutable
class OtherBandSetItem {
  const OtherBandSetItem({
    required this.id,
    required this.type,
    this.songId,
    this.transpose = 0,
    this.sequence,
    this.icon,
    this.note,
    this.played,
  });

  factory OtherBandSetItem.fromJson(Map<String, dynamic> json) {
    final kind = readItemType(json['type'], json['icon']);
    final song = kind.type == SetItemType.song;
    return OtherBandSetItem(
      id: textOrNull(json['id']) ?? '',
      type: kind.type,
      songId: song ? textOrNull(json['song']) : null,
      transpose: song ? intOrNull(json['transpose']) ?? 0 : 0,
      sequence: song ? textOrNull(json['sequence']) : null,
      icon: kind.icon,
      note: song ? null : textOrNull(json['note']),
      played: switch (json['played']) {
        final Map<String, dynamic> p when song => PlayedValues.fromJson(p),
        _ => null,
      },
    );
  }

  final String id;
  final SetItemType type;
  final String? songId;
  final int transpose;
  final String? sequence;

  /// Key of a marker's icon; null for songs.
  final String? icon;

  /// A marker's text; null for songs.
  final String? note;

  /// How the song was played, frozen on the gig day (ADR-0046).
  final PlayedValues? played;

  bool get isSong => type == SetItemType.song;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': writeItemType(type, icon),
    'song': ?songId,
    if (transpose != 0) 'transpose': transpose,
    'sequence': ?sequence,
    'icon': ?icon,
    'note': ?note,
    if (played case final p? when !p.isEmpty) 'played': p.toJson(),
  };
}

/// A set of another band of the organization.
@immutable
class OtherBandSet {
  const OtherBandSet({
    required this.id,
    required this.bandId,
    required this.name,
    required this.gigDate,
    this.extraDates = const [],
    this.venue,
    this.items = const [],
  });

  factory OtherBandSet.fromJson(Map<String, dynamic> json) {
    final date = json['gig_date'] as String? ?? '';
    final venue = json['venue'] as String? ?? '';
    return OtherBandSet(
      id: json['id'] as String? ?? '',
      bandId: json['band'] as String? ?? '',
      name: json['name'] as String? ?? '',
      gigDate: DateTime.tryParse(date)?.toLocal() ?? DateTime(2000),
      extraDates: [
        for (final d in json['extra_dates'] as List? ?? const [])
          if (d is String) ?DateTime.tryParse(d)?.toLocal(),
      ],
      venue: venue.isEmpty ? null : venue,
      items: [
        for (final i in json['items'] as List? ?? const [])
          if (i is Map) OtherBandSetItem.fromJson(i.cast<String, dynamic>()),
      ],
    );
  }

  final String id;
  final String bandId;
  final String name;

  /// The gig date; every set of another band has one (ADR-0081 §1).
  final DateTime gigDate;

  /// The further dates of the set (ADR-0088, #1840).
  final List<DateTime> extraDates;

  /// Every date of the set, sorted.
  List<DateTime> get dates => sortedGigDates([gigDate, ...extraDates]);

  /// The first date on the day of [today] or later, or null.
  DateTime? nextDate(DateTime today) {
    final start = DateTime(today.year, today.month, today.day);
    return dates.where((d) => !d.isBefore(start)).firstOrNull;
  }

  final String? venue;
  final List<OtherBandSetItem> items;

  Map<String, dynamic> toJson() => {
    'id': id,
    'band': bandId,
    'name': name,
    'gig_date': gigDate.toUtc().toIso8601String().replaceFirst('T', ' '),
    'extra_dates': [
      for (final d in extraDates)
        d.toUtc().toIso8601String().replaceFirst('T', ' '),
    ],
    'venue': venue ?? '',
    'items': [for (final i in items) i.toJson()],
  };
}

/// A set of another band a song is in (ADR-0081 §7).
typedef OtherBandGig = ({String bandName, String setName, DateTime date});

/// How far before and after today a song tile names the sets of other bands
/// (ADR-0081 §7).
const otherBandGigWindow = Duration(days: 28);

/// A band whose sets are shown: its name only.
typedef OtherBand = ({String id, String name, String organizationId});

/// The band arrangement of a song in a set of another band (ADR-0025).
typedef OtherBandArrangement = ({
  String bandId,
  String songId,
  int transpose,
  String? sequence,
  int? tempo,
});

/// The sets of the other bands, their bands and the arrangements of their
/// songs, as the server returned them at [fetchedAt].
@immutable
class OtherBandSets {
  const OtherBandSets({
    this.sets = const [],
    this.bands = const [],
    this.arrangements = const [],
    this.fetchedAt,
  });

  static const empty = OtherBandSets();

  factory OtherBandSets.fromJson(
    Map<String, dynamic> json, {
    DateTime? fetchedAt,
  }) {
    List<Map<String, dynamic>> list(String key) => [
      for (final x in json[key] as List? ?? const [])
        if (x is Map) x.cast<String, dynamic>(),
    ];
    return OtherBandSets(
      sets: [for (final s in list('sets')) OtherBandSet.fromJson(s)],
      bands: [
        for (final b in list('bands'))
          (
            id: b['id'] as String? ?? '',
            name: b['name'] as String? ?? '',
            organizationId: b['organization'] as String? ?? '',
          ),
      ],
      arrangements: [
        for (final a in list('arrangements'))
          (
            bandId: a['band'] as String? ?? '',
            songId: a['song'] as String? ?? '',
            transpose: (a['transpose'] as num?)?.toInt() ?? 0,
            sequence: switch (a['sequence']) {
              final String s when s.isNotEmpty => s,
              _ => null,
            },
            tempo: switch (a['tempo']) {
              final num t when t > 0 => t.toInt(),
              _ => null,
            },
          ),
      ],
      fetchedAt: fetchedAt,
    );
  }

  /// Reads the stored form; a value that cannot be read is [empty].
  factory OtherBandSets.decode(String data, {DateTime? fetchedAt}) {
    try {
      final json = jsonDecode(data);
      if (json is Map<String, dynamic>) {
        return OtherBandSets.fromJson(json, fetchedAt: fetchedAt);
      }
    } on FormatException {
      // Stored by a broken version: nothing to show until the next sync.
    }
    return OtherBandSets(fetchedAt: fetchedAt);
  }

  final List<OtherBandSet> sets;
  final List<OtherBand> bands;
  final List<OtherBandArrangement> arrangements;

  /// When the sync stored them; null when it never did.
  final DateTime? fetchedAt;

  Map<String, dynamic> toJson() => {
    'sets': [for (final s in sets) s.toJson()],
    'bands': [
      for (final b in bands)
        {'id': b.id, 'name': b.name, 'organization': b.organizationId},
    ],
    'arrangements': [
      for (final a in arrangements)
        {
          'band': a.bandId,
          'song': a.songId,
          'transpose': a.transpose,
          'sequence': a.sequence ?? '',
          'tempo': a.tempo ?? 0,
        },
    ],
  };

  String encode() => jsonEncode(toJson());

  /// Only the sets and bands of the organization [organizationId].
  OtherBandSets ofOrganization(String organizationId) {
    final ids = {
      for (final b in bands)
        if (b.organizationId == organizationId) b.id,
    };
    return OtherBandSets(
      sets: [
        for (final s in sets)
          if (ids.contains(s.bandId)) s,
      ],
      bands: [
        for (final b in bands)
          if (ids.contains(b.id)) b,
      ],
      arrangements: [
        for (final a in arrangements)
          if (ids.contains(a.bandId)) a,
      ],
      fetchedAt: fetchedAt,
    );
  }

  OtherBand? band(String id) => bands.where((b) => b.id == id).firstOrNull;

  /// Per song, the sets of other bands it is in whose gig date lies within
  /// [otherBandGigWindow] before or after [today], the nearest first (and of
  /// two equally near ones the upcoming one). A song in one set twice counts
  /// once.
  Map<String, List<OtherBandGig>> gigsAround(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    final result = <String, List<OtherBandGig>>{};
    for (final set in sets) {
      // The date of the set nearest to today (ADR-0088).
      final date = set.dates
          .map((d) => DateTime(d.year, d.month, d.day))
          .reduce(
            (a, b) => b.difference(day).abs() < a.difference(day).abs() ? b : a,
          );
      if (date.difference(day).abs() > otherBandGigWindow) continue;
      final name = band(set.bandId)?.name ?? '';
      final songs = {for (final i in set.items) ?i.songId};
      for (final song in songs) {
        result.putIfAbsent(song, () => []).add((
          bandName: name,
          setName: set.name,
          date: date,
        ));
      }
    }
    int distance(OtherBandGig g) => g.date.difference(day).inDays.abs();
    for (final gigs in result.values) {
      gigs.sort((a, b) {
        final d = distance(a).compareTo(distance(b));
        return d != 0 ? d : b.date.compareTo(a.date);
      });
    }
    return result;
  }

  OtherBandSet? set(String id) => sets.where((s) => s.id == id).firstOrNull;

  OtherBandArrangement? arrangement(String bandId, String songId) =>
      arrangements
          .where((a) => a.bandId == bandId && a.songId == songId)
          .firstOrNull;

  /// The key, tempo and sequence the song [item] of [set] sounds with, and
  /// whether they are derived from today's song and arrangement instead of
  /// frozen on the gig day (ADR-0046 *Fallback*). Null for a marker or a
  /// song this device does not have.
  ({PlayedValues values, bool approximate})? valuesOf(
    OtherBandSet set,
    OtherBandSetItem item,
    SongEntry? song,
  ) {
    if (!item.isSong) return null;
    if (item.played case final p? when !p.isEmpty) {
      return (values: p, approximate: false);
    }
    if (song == null) return null;
    final a = arrangement(set.bandId, song.id);
    final base = song.songKey == null ? null : cp.Key.tryParse(song.songKey!);
    return (
      values: PlayedValues(
        key: base
            ?.transpose((a?.transpose ?? 0) + item.transpose)
            .format(cp.ChordNotation.international),
        tempo: a?.tempo ?? song.tempo,
        sequence: item.sequence ?? a?.sequence ?? song.sequence,
      ),
      approximate: true,
    );
  }
}
