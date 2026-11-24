import 'package:intl/intl.dart';

/// Display formatting shared by features (DOMAIN-4, UI-10). Pure functions:
/// pass the locale (`Localizations.localeOf(context).toLanguageTag()`).

/// `1`, `1,5`, `0,25` (vi) or `1.5` (en): no trailing zeros.
String formatQuantity(num value, String locale) {
  return NumberFormat('#,##0.##', locale).format(value);
}

/// `1 kg`, `2,5 hộp`.
String formatQuantityWithUnit(num value, String unit, String locale) {
  return '${formatQuantity(value, locale)} $unit';
}

/// `125.000 ₫`.
String formatMoney(num amount, String locale) {
  return NumberFormat.currency(
    locale: locale,
    symbol: '₫',
    decimalDigits: 0,
  ).format(amount);
}

/// `29/10/2026` (vi) or `10/29/2026` (en).
String formatDate(DateTime date, String locale) {
  return DateFormat.yMd(locale).format(date.toLocal());
}

/// `Thứ Hai, 26 tháng 10` (vi).
String formatLongDate(DateTime date, String locale) {
  return DateFormat.MMMMEEEEd(locale).format(date.toLocal());
}

/// Whole calendar days from [from] to [to] in local time, ignoring the time
/// of day: tomorrow is 1, yesterday is -1.
int daysBetween(DateTime from, DateTime to) {
  final start = DateTime(
    from.toLocal().year,
    from.toLocal().month,
    from.toLocal().day,
  );
  final end = DateTime(to.toLocal().year, to.toLocal().month, to.toLocal().day);
  // Round: DST shifts make some days 23 or 25 hours long.
  return (end.difference(start).inHours / 24).round();
}
