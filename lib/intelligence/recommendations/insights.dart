import '../../core/money.dart';
import '../../data/models.dart';
import '../anomaly_rules/anomalies.dart';

abstract final class Insights {
  static List<String> generate(Ledger ledger, DateTime now) {
    final result = <String>[];
    final current = ledger.sum(now, now);
    final previousMonth = monthShift(now, -1);
    // Compare the same elapsed days in both months, never partial vs full month.
    final previousLastDay = DateTime(now.year, now.month, 0).day;
    final previous = ledger
        .actual(now)
        .where(
          (t) =>
              t.isExpense &&
              inMonth(t.date, previousMonth) &&
              t.date.day <= now.day.clamp(1, previousLastDay),
        )
        .fold(0, (s, t) => s + t.amount);
    if (previous > 0) {
      final pct = ((current - previous) * 100 / previous).round();
      result.add(
        'Vos dépenses ont ${pct >= 0 ? 'augmenté' : 'diminué'} de ${pct.abs()} % par rapport à la même période du mois précédent.',
      );
    }
    final categories =
        ledger.categories
            .map((c) => (c, ledger.sum(now, now, category: c.id)))
            .toList()
          ..sort((a, b) => b.$2.compareTo(a.$2));
    if (categories.isNotEmpty && categories.first.$2 > 0) {
      final top = categories.first;
      result.add(
        '${top.$1.name} est votre premier poste de dépenses : ${ledger.money(top.$2)} ce mois-ci. Une réduction de 10 % représenterait ${ledger.money(top.$2 ~/ 10)}.',
      );
    }
    if (ledger.actual(now).isEmpty) {
      result.add(
        'Votre prochaine bonne habitude commence ici. Ajoutez un revenu et votre première dépense pour découvrir vos tendances.',
      );
    }
    if (result.isEmpty) {
      result.add(
        'Continuez à enregistrer vos opérations pour enrichir votre analyse personnalisée.',
      );
    }
    return result;
  }

  static List<AlertEvent> alerts(Ledger ledger, DateTime now) {
    final result = AnomalyDetector.detect(ledger, now);
    for (final b in ledger.budgets.where((b) => b.month == monthKey(now))) {
      final used = ledger.sum(now, now, category: b.categoryId);
      for (final threshold in {b.threshold, 90, 100}) {
        if (used * 100 >= b.limit * threshold) {
          result.add(
            AlertEvent(
              'budget:${b.id}:$threshold',
              'Budget ${ledger.category(b.categoryId).name}',
              'Seuil de $threshold % atteint : ${ledger.money(used)} sur ${ledger.money(b.limit)}.',
              'budget',
              now,
            ),
          );
        }
      }
    }
    for (final goal in ledger.goals) {
      final saved = ledger.saved(goal.id);
      for (final threshold in [50, 100]) {
        if (saved * 100 >= goal.target * threshold) {
          result.add(
            AlertEvent(
              'goal:${goal.id}:$threshold',
              'Objectif ${goal.name}',
              '$threshold % de votre objectif atteint. Vous avez réservé ${ledger.money(saved)}.',
              'goal',
              now,
            ),
          );
        }
      }
    }
    for (final payment in ledger.recurring) {
      if (payment.nextDate.difference(now).inDays <= 3) {
        result.add(
          AlertEvent(
            'recurring:${payment.id}:${monthKey(payment.nextDate)}',
            'Paiement à venir',
            '${payment.name} : ${ledger.money(payment.amount)} le ${payment.nextDate.day}/${payment.nextDate.month}.',
            'recurring',
            now,
          ),
        );
      }
    }
    return result;
  }
}
