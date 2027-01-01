import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'section_header.dart';

/// An entry of a list sorted by time, under the heading of its day when it
/// is the first one of it: *Today*, *Yesterday* or the date.
class DayGrouped extends StatelessWidget {
  const DayGrouped({
    super.key,
    required this.day,
    required this.previous,
    required this.child,
  });

  /// When the entry happened, in local time.
  final DateTime day;

  /// When the entry above it happened; null for the first one.
  final DateTime? previous;
  final Widget child;

  static String label(BuildContext context, DateTime at, {DateTime? now}) {
    final l10n = AppLocalizations.of(context);
    final today = now ?? DateTime.now();
    if (DateUtils.isSameDay(at, today)) return l10n.dayToday;
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    if (DateUtils.isSameDay(at, yesterday)) return l10n.dayYesterday;
    return DateFormat.yMMMMEEEEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(at);
  }

  @override
  Widget build(BuildContext context) => DateUtils.isSameDay(day, previous)
      ? child
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [SectionHeader(label(context, day)), child],
        );
}
