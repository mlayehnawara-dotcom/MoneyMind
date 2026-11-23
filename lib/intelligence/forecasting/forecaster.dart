import '../../core/money.dart';
import '../../data/models.dart';

class Forecast {
  const Forecast(this.values, this.months, this.estimate, this.mae);
  final List<int> values;
  final List<DateTime> months;
  final int? estimate, mae;
  bool get sufficient => estimate != null;
}

/// Weighted moving average over at most six completed, consecutive months.
/// Empty months inside the observed period are zero; the active month is excluded.
abstract final class Forecaster {
  static Forecast predict(Ledger ledger, DateTime now, {String? category}) {
    final history =
        ledger
            .actual(now)
            .where(
              (t) =>
                  t.isExpense &&
                  (category == null || t.categoryId == category) &&
                  t.date.isBefore(monthStart(now)),
            )
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    if (history.isEmpty) return const Forecast([], [], null, null);
    final first = monthStart(history.first.date);
    final count = ((now.year - first.year) * 12 + now.month - first.month)
        .clamp(0, 6);
    final months = List.generate(count, (i) => monthShift(now, i - count));
    final values = months
        .map((m) => ledger.sum(m, now, category: category))
        .toList();
    if (values.length < 3) return Forecast(values, months, null, null);
    final weight = values.length * (values.length + 1) ~/ 2;
    final weighted = values.indexed.fold(0, (s, e) => s + (e.$1 + 1) * e.$2);
    final estimate = (weighted + weight ~/ 2) ~/ weight;
    // Historical one-step errors against the previous month's expense total.
    final mae = values.length < 6
        ? null
        : List.generate(
                values.length - 1,
                (i) => (values[i + 1] - values[i]).abs(),
              ).fold(0, (a, b) => a + b) ~/
              (values.length - 1);
    return Forecast(values, months, estimate, mae);
  }
}
