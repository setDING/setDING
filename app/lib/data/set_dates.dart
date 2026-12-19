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

  /// The dates before the day of [today]: the plays of the set (ADR-0046).
  List<DateTime> datesBefore(DateTime today) {
    final start = DateTime(today.year, today.month, today.day);
    return [
      for (final d in dates)
        if (d.isBefore(start)) d,
    ];
  }
}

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
