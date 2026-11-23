import 'dart:math' as math;

import '../data/models.dart';
import 'forecasting/forecaster.dart';

class Simulation {
  const Simulation({
    required this.current,
    required this.purchase,
    required this.reduced,
    required this.monthEnd,
    required this.risk,
    required this.goalShortfall,
    required this.remainingBudget,
  });
  final int current, purchase, reduced, goalShortfall;
  final int? monthEnd, remainingBudget;
  final String risk;
}

abstract final class Simulator {
  static Simulation run(
    Ledger ledger,
    DateTime now,
    int amount, {
    bool income = false,
    int reductionPercent = 10,
  }) {
    if (amount < 0 || reductionPercent < 0 || reductionPercent > 100) {
      throw ArgumentError('Scénario invalide.');
    }
    final balance = ledger.balance(now);
    final change = income ? amount : -amount;
    final expense = ledger.sum(now, now);
    final days = DateTime(now.year, now.month + 1, 0).day;
    // Current-month run rate, requiring seven observed calendar days and records.
    final forecast = Forecaster.predict(ledger, now);
    final expected =
        forecast.estimate ??
        (now.day >= 7 && expense > 0 ? expense * days ~/ now.day : null);
    final remaining = expected == null ? null : math.max(0, expected - expense);
    final planned = ledger.entries
        .where(
          (t) =>
              t.planned &&
              t.isExpense &&
              t.date.year == now.year &&
              t.date.month == now.month &&
              !t.date.isBefore(now),
        )
        .fold(0, (s, t) => s + t.amount);
    final currentAvailable = ledger.available(now);
    final after = currentAvailable + change;
    final limits = ledger.budgets
        .where(
          (b) =>
              b.month == '${now.year}-${now.month.toString().padLeft(2, '0')}',
        )
        .fold(0, (s, b) => s + b.limit);
    return Simulation(
      current: balance,
      purchase: balance + change,
      reduced: balance + change + ((remaining ?? 0) * reductionPercent ~/ 100),
      monthEnd: remaining == null
          ? null
          : balance + change - remaining - planned,
      remainingBudget: limits == 0
          ? null
          : limits - expense + (income ? 0 : -amount),
      goalShortfall: math.max(0, -after),
      risk: after < 0
          ? 'Élevé'
          : currentAvailable > 0 && after * 100 < currentAvailable * 20
          ? 'Modéré'
          : 'Faible',
    );
  }
}
