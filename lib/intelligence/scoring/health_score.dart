import 'dart:math' as math;

import '../../core/money.dart';
import '../../data/models.dart';
import '../forecasting/forecaster.dart';

class ScoreFactor {
  const ScoreFactor(this.label, this.weight, this.value, this.explanation);
  final String label, explanation;
  final int weight;
  final double? value;
}

class HealthScore {
  const HealthScore(this.score, this.factors);
  final int? score;
  final List<ScoreFactor> factors;
  static HealthScore calculate(Ledger ledger, DateTime now) {
    final income = ledger.sum(now, now, expense: false);
    final expense = ledger.sum(now, now);
    final budgets = ledger.budgets
        .where((b) => b.month == monthKey(now))
        .toList();
    final limit = budgets.fold(0, (s, b) => s + b.limit);
    final overspend = budgets.fold(
      0,
      (s, b) =>
          s +
          math.max(0, ledger.sum(now, now, category: b.categoryId) - b.limit),
    );
    final history = Forecaster.predict(ledger, now);
    final values = history.values;
    final mean = values.isEmpty
        ? 0.0
        : values.reduce((a, b) => a + b) / values.length;
    final cv = mean == 0
        ? 0.0
        : math.sqrt(
                values.fold(0.0, (s, v) => s + math.pow(v - mean, 2)) /
                    values.length,
              ) /
              mean;
    final recurring = ledger
        .actual(now)
        .where((t) => t.isExpense && t.recurring && inMonth(t.date, now))
        .fold(0, (s, t) => s + t.amount);
    final factors = [
      ScoreFactor(
        'Taux d’épargne',
        30,
        income > 0
            ? ((income - expense) / income / .2).clamp(0, 1).toDouble()
            : null,
        'Épargne nette du mois / revenus comptabilisés. 20 % atteint la note maximale.',
      ),
      ScoreFactor(
        'Respect des budgets',
        25,
        limit > 0 ? (1 - overspend / limit).clamp(0, 1).toDouble() : null,
        '1 − dépassements cumulés / somme des plafonds du mois.',
      ),
      ScoreFactor(
        'Stabilité des dépenses',
        15,
        values.length >= 3 && mean > 0 ? (1 - cv).clamp(0, 1).toDouble() : null,
        '1 − coefficient de variation sur les mois complets observés (3 minimum).',
      ),
      ScoreFactor(
        'Réserve disponible',
        20,
        values.length >= 3 && mean > 0
            ? (ledger.available(now) / (mean * 3)).clamp(0, 1).toDouble()
            : null,
        'Solde non réservé / trois mois de dépenses historiques moyennes.',
      ),
      ScoreFactor(
        'Charges récurrentes',
        10,
        income > 0 ? (1 - recurring / income).clamp(0, 1).toDouble() : null,
        '1 − charges récurrentes comptabilisées / revenus comptabilisés du mois.',
      ),
    ];
    final known = factors.where((f) => f.value != null).toList();
    final weight = known.fold(0, (s, f) => s + f.weight);
    final score = weight == 0
        ? null
        : (known.fold(0.0, (s, f) => s + f.weight * f.value!) * 100 / weight)
              .round();
    return HealthScore(score, factors);
  }
}
