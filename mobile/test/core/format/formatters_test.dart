import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:smart_market/core/format/formatters.dart';

void main() {
  setUpAll(initializeDateFormatting);

  test('formatQuantity drops trailing zeros and uses the locale separator', () {
    expect(formatQuantity(2, 'vi'), '2');
    expect(formatQuantity(1.5, 'vi'), '1,5');
    expect(formatQuantity(1.5, 'en'), '1.5');
    expect(formatQuantity(0.25, 'vi'), '0,25');
  });

  test('formatQuantityWithUnit', () {
    expect(formatQuantityWithUnit(500, 'g', 'vi'), '500 g');
  });

  test('formatMoney', () {
    expect(formatMoney(125000, 'vi'), contains('125.000'));
    expect(formatMoney(125000, 'vi'), contains('₫'));
  });

  test('formatDate', () {
    expect(formatDate(DateTime(2026, 10, 29), 'vi'), '29/10/2026');
  });

  group('daysBetween', () {
    test('counts calendar days, ignoring the time of day', () {
      expect(
        daysBetween(
          DateTime(2026, 10, 26, 23, 59),
          DateTime(2026, 10, 27, 0, 1),
        ),
        1,
      );
      expect(
        daysBetween(DateTime(2026, 10, 26, 8), DateTime(2026, 10, 26, 20)),
        0,
      );
      expect(daysBetween(DateTime(2026, 10, 26), DateTime(2026, 10, 29)), 3);
      expect(daysBetween(DateTime(2026, 10, 29), DateTime(2026, 10, 26)), -3);
    });

    test('crosses month and year boundaries', () {
      expect(daysBetween(DateTime(2026, 12, 30), DateTime(2027, 1, 2)), 3);
      expect(daysBetween(DateTime(2028, 2, 28), DateTime(2028, 3, 1)), 2);
    });
  });
}
