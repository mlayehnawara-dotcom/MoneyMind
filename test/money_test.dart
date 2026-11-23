import 'package:flutter_test/flutter_test.dart';
import 'package:moneymind/core/money.dart';

void main() {
  group('Decimal-safe currency', () {
    test('TND has three digits and accepts comma', () {
      expect(Money.parse('12,345'), 12345);
      expect(Money.parse('0.001'), 1);
      expect(Money.parse('10'), 10000);
      expect(Money.parse('0.1') + Money.parse('0.2'), 300);
    });
    test('EUR uses two decimals but the same integer storage unit', () {
      expect(Money.parse('12.34', currency: 'EUR'), 12340);
      expect(
        () => Money.parse('12.345', currency: 'EUR'),
        throwsFormatException,
      );
      expect(Money.input(12340, currency: 'EUR'), '12.34');
    });
    test(
      'rejects zero, negatives, NaN, exponents, extra precision and overflow',
      () {
        for (final text in [
          '',
          '0',
          '-1',
          'NaN',
          '1e4',
          '1.2345',
          '1.2.3',
          '1000000001',
        ]) {
          expect(() => Money.parse(text), throwsFormatException, reason: text);
        }
      },
    );
    test('format keeps thousandths and negative sign', () {
      expect(Money.format(12345), '12,345 DT');
      expect(Money.format(-1), '−0,001 DT');
      expect(Money.input(1), '0.001');
      expect(Money.format(1000000000000), contains('000,000 DT'));
    });
    test('month keys handle year boundaries', () {
      expect(monthKey(monthShift(DateTime(2026, 1, 31), -1)), '2025-12');
    });
  });
}
