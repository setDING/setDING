import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:intl/date_symbols.dart';
import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

import '../settings/settings.dart';

/// The Material localizations with the first day of the week of the
/// personal setting (#1837).
///
/// Flutter takes the first day of the week of every calendar (date picker,
/// date range picker) from the date symbols of the language. This delegate
/// stands before `GlobalMaterialLocalizations.delegate` in the app's list:
/// for [FirstDayOfWeek.auto] it returns those localizations unchanged,
/// otherwise the same ones built on date symbols with the chosen first day.
class FirstDayOfWeekLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const FirstDayOfWeekLocalizationsDelegate(this.firstDay);

  final FirstDayOfWeek firstDay;

  static final _loaded = <(Locale, FirstDayOfWeek), MaterialLocalizations>{};

  @override
  bool isSupported(Locale locale) =>
      GlobalMaterialLocalizations.delegate.isSupported(locale);

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final base = GlobalMaterialLocalizations.delegate.load(locale);
    // The intl symbol of the day the week starts with: 0 is Monday.
    final symbol = switch (firstDay) {
      FirstDayOfWeek.auto => null,
      FirstDayOfWeek.monday => 0,
      FirstDayOfWeek.sunday => 6,
    };
    if (symbol == null) return base;
    // Loading the base localizations also loads the date symbols.
    return base.then(
      (_) => SynchronousFuture(
        _loaded.putIfAbsent((locale, firstDay), () => _build(locale, symbol)),
      ),
    );
  }

  @override
  bool shouldReload(FirstDayOfWeekLocalizationsDelegate old) =>
      old.firstDay != firstDay;

  static MaterialLocalizations _build(Locale locale, int firstDaySymbol) {
    final full = intl.Intl.canonicalizedLocale(locale.toString());
    final name = intl.DateFormat.localeExists(full)
        ? full
        : intl.DateFormat.localeExists(locale.languageCode)
        ? locale.languageCode
        : null;
    final numbers = intl.NumberFormat.localeExists(full)
        ? full
        : intl.NumberFormat.localeExists(locale.languageCode)
        ? locale.languageCode
        : null;
    // Only the long date format gives the calendars their first day.
    final long = intl.DateFormat.yMMMMEEEEd(name);
    final symbols = DateSymbols.deserializeFromMap(
      long.dateSymbols.serializeToMap()..['FIRSTDAYOFWEEK'] = firstDaySymbol,
    );
    return getMaterialTranslation(
      locale,
      intl.DateFormat.y(name),
      intl.DateFormat.yMd(name),
      intl.DateFormat.yMMMd(name),
      intl.DateFormat.MMMEd(name),
      _DateFormatWithSymbols(long.pattern!, name, symbols),
      intl.DateFormat.yMMMM(name),
      intl.DateFormat.MMMd(name),
      intl.NumberFormat.decimalPattern(numbers),
      intl.NumberFormat('00', numbers),
    )!;
  }
}

/// A date format that reads its [dateSymbols] from [_symbols].
class _DateFormatWithSymbols extends intl.DateFormat {
  _DateFormatWithSymbols(super.pattern, super.locale, this._symbols);

  final DateSymbols _symbols;

  @override
  DateSymbols get dateSymbols => _symbols;
}
