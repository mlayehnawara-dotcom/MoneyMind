import 'package:intl/intl.dart';

/// Every stored value uses 1/1000 of the selected currency, including EUR/USD.
/// No financial sum uses binary floating point. Doubles are for charts/ratios.
abstract final class Money {
  static int decimals(String currency) => currency == 'TND' ? 3 : 2;

  static int parse(String text, {String currency = 'TND'}) {
    final input = text.trim().replaceAll(',', '.');
    final precision = decimals(currency);
    if (!RegExp('^\\d+(?:\\.\\d{1,$precision})?\$').hasMatch(input)) {
      throw FormatException(
        'Saisissez un montant positif ($precision décimales maximum).',
      );
    }
    final parts = input.split('.');
    final amount =
        int.parse(parts[0]) * 1000 +
        (parts.length == 1 ? 0 : int.parse(parts[1].padRight(3, '0')));
    if (amount <= 0 || amount > 1000000000000) {
      throw const FormatException(
        'Le montant doit être compris entre 0 et 1 milliard.',
      );
    }
    return amount;
  }

  static String input(int amount, {String currency = 'TND'}) {
    final d = decimals(currency);
    final fraction = (amount.abs() % 1000).toString().padLeft(3, '0');
    return '${amount < 0 ? '-' : ''}${amount.abs() ~/ 1000}.${fraction.substring(0, d)}';
  }

  static String format(
    int amount, {
    String currency = 'TND',
    bool compact = false,
  }) {
    if (compact && amount.abs() >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)} k $currency';
    }
    // Format the integer and fractional part separately to preserve exact values.
    final integer = NumberFormat.decimalPattern('fr')
        .format(amount.abs() ~/ 1000);
    final fraction = (amount.abs() % 1000).toString().padLeft(3, '0');
    return '${amount < 0 ? '−' : ''}$integer,${fraction.substring(0, decimals(currency))} ${currency == 'TND' ? 'DT' : currency}';
  }
}

String monthKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}';
DateTime monthStart(DateTime date) => DateTime(date.year, date.month);
DateTime monthShift(DateTime date, int offset) =>
    DateTime(date.year, date.month + offset);
bool inMonth(DateTime date, DateTime month) =>
    monthKey(date) == monthKey(month);
