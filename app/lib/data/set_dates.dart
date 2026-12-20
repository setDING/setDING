import 'database.dart';

/// The dates of a set (ADR-0088, #1840): [SetlistEntry.gigDate] is the first
/// one, [SetlistEntry.extraDates] the further ones.
extension SetDates on SetlistEntry {
  /// Every date of the set, sorted, without duplicates; empty for a set
  /// without a date.
  List<DateTime> get dates => switch (gigDate) {
    final first? => sortedGigDates([first, ...extraDates]),
    null => const [],
  };

  /// The first date on the day of [today] or later, or null when every date
  /// has passed (or the set has none). A gig today is still upcoming.
  DateTime? nextDate(DateTime today) {
    final start = DateTime(today.year, today.month, today.day);
    for (final d in dates) {
      if (!d.isBefore(start)) return d;
    }
    return null;
  }

  /// The last date of the set, or null without one.
  DateTime? get lastDate => dates.isEmpty ? null : dates.last;

  /// The dates played by [now]: the plays of the set (ADR-0046,
  /// [isPlayedAt]).
  List<DateTime> playedDates(DateTime now) => [
    for (final d in dates)
      if (isPlayedAt(d, now)) d,
  ];
}

/// Whether the gig date of a set has a time of day (#1838): a set without
/// one is stored at local midnight, so a gig at 00:00 shows no time.
bool hasGigTime(DateTime date) => date.hour != 0 || date.minute != 0;

/// How long after its start time a gig counts as played (#1902): about an
/// hour of service and an hour to spare.
const playedAfterStart = Duration(hours: 2);

/// The moment from which [date] of a set counts as played (ADR-0046,
/// #1902): [playedAfterStart] after its time of day, or the next day for a
/// date without a time.
DateTime playedFrom(DateTime date) => hasGigTime(date)
    ? date.add(playedAfterStart)
    : DateTime(date.year, date.month, date.day + 1);

/// Whether [date] of a set is a play at [now] ([playedFrom]).
bool isPlayedAt(DateTime date, DateTime now) => !now.isBefore(playedFrom(date));

/// [dates] sorted, each moment once.
List<DateTime> sortedGigDates(Iterable<DateTime> dates) {
  final seen = <int>{};
  return [
    for (final d in [...dates]..sort())
      if (seen.add(d.millisecondsSinceEpoch)) d,
  ];
}

/// The first and the further dates of a set as they are stored: the
/// earliest of [dates] and the rest, sorted (ADR-0088 §2).
({DateTime? gigDate, List<DateTime> extraDates}) splitGigDates(
  Iterable<DateTime> dates,
) {
  final sorted = sortedGigDates(dates);
  return sorted.isEmpty
      ? (gigDate: null, extraDates: const [])
      : (gigDate: sorted.first, extraDates: sorted.sublist(1));
}

/// The further dates of a set as an archive or backup writes them: local
/// ISO strings like `gigDate`.
List<String> writeExtraDates(SetlistEntry set) => [
  for (final d in set.extraDates) d.toIso8601String(),
];

/// The further dates of a set read from an archive or backup; entries that
/// are not dates are left out, and older files have none.
List<DateTime> readExtraDates(Object? json) => [
  if (json is List)
    for (final d in json)
      if (d is String) ?DateTime.tryParse(d),
];
