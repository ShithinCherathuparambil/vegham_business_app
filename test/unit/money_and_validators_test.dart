import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_business_app/core/formatters/money_formatter.dart';
import 'package:vegham_business_app/core/validation/validators.dart';

void main() {
  group('MoneyFormatter', () {
    test('parses rupees to exact paise', () {
      expect(MoneyFormatter.parseRupeesToPaise('120'), 12000);
      expect(MoneyFormatter.parseRupeesToPaise('120.5'), 12050);
      expect(MoneyFormatter.parseRupeesToPaise('120.05'), 12005);
      expect(MoneyFormatter.parseRupeesToPaise('-10'), isNull);
      expect(MoneyFormatter.parseRupeesToPaise('abc'), isNull);
    });

    test('formats paise to INR string', () {
      expect(MoneyFormatter.formatPaise(12050), '₹120.50');
      expect(MoneyFormatter.formatPaise(0), '₹0.00');
    });
  });

  group('AppValidators', () {
    test('validates offer price <= selling price', () {
      expect(AppValidators.offerPrice('100', '120'), isNull);
      expect(AppValidators.offerPrice('150', '120'), isNotNull);
    });

    test('validates piece quantity as integer', () {
      expect(AppValidators.quantity('5', unit: 'piece'), isNull);
      expect(AppValidators.quantity('5.5', unit: 'piece'), isNotNull);
      expect(AppValidators.quantity('2.250', unit: 'kg'), isNull);
    });
  });
}
