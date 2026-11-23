import 'dart:math' as math;

import '../../data/models.dart';

double median(List<int> values) {
  final sorted = [...values]..sort();
  if (sorted.isEmpty) return 0;
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle].toDouble()
      : (sorted[middle - 1] + sorted[middle]) / 2;
}

abstract final class AnomalyDetector {
  static List<AlertEvent> detect(Ledger ledger, DateTime now) {
    final entries = ledger.actual(now).where((t) => t.isExpense).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final result = <AlertEvent>[];
    for (final candidate in entries) {
      if (now.difference(candidate.date).inDays > 31) continue;
      final baseline = entries
          .where(
            (t) =>
                t.categoryId == candidate.categoryId &&
                t.date.isBefore(candidate.date) &&
                candidate.date.difference(t.date).inDays <= 180,
          )
          .map((t) => t.amount)
          .toList();
      if (baseline.length >= 5) {
        final center = median(baseline);
        final mad = median(
          baseline.map((v) => (v - center).abs().round()).toList(),
        );
        final threshold = center + math.max(3 * 1.4826 * mad, center * 1.5);
        if (candidate.amount > threshold) {
          result.add(
            AlertEvent(
              'anomaly:amount:${candidate.id}',
              'Dépense inhabituelle',
              '${candidate.description} : ${ledger.money(candidate.amount)}. Montant supérieur au seuil robuste de ${ledger.money(threshold.round())} dans ${ledger.category(candidate.categoryId).name}. Base : ${baseline.length} achats antérieurs.',
              'anomaly',
              candidate.date,
            ),
          );
        }
      }
      final duplicates = entries.where(
        (t) =>
            t.id != candidate.id &&
            t.date.isBefore(candidate.date) &&
            candidate.date.difference(t.date).inMinutes <= 10 &&
            t.amount == candidate.amount &&
            t.categoryId == candidate.categoryId &&
            t.merchant == candidate.merchant,
      );
      if (duplicates.isNotEmpty) {
        result.add(
          AlertEvent(
            'anomaly:duplicate:${candidate.id}',
            'Dépenses similaires',
            'Deux dépenses de ${ledger.money(candidate.amount)} dans la même catégorie en moins de 10 minutes. Vérifiez s’il s’agit d’un doublon.',
            'anomaly',
            candidate.date,
          ),
        );
      }
    }
    if (entries.isNotEmpty) {
      final today = DateTime(now.year, now.month, now.day);
      final activeDays = today
          .difference(
            DateTime(
              entries.first.date.year,
              entries.first.date.month,
              entries.first.date.day,
            ),
          )
          .inDays;
      if (activeDays >= 14) {
        final dailyAmounts = <int>[], dailyCounts = <int>[];
        for (var offset = 1; offset <= math.min(28, activeDays); offset++) {
          final date = today.subtract(Duration(days: offset));
          final day = entries
              .where(
                (t) =>
                    t.date.year == date.year &&
                    t.date.month == date.month &&
                    t.date.day == date.day,
              )
              .toList();
          dailyCounts.add(day.length);
          if (day.isNotEmpty) {
            dailyAmounts.add(day.fold(0, (s, t) => s + t.amount));
          }
        }
        final current = entries.where((t) => !t.date.isBefore(today)).toList();
        final countLimit = math.max(6, (median(dailyCounts) * 3).ceil());
        final key = today.toIso8601String().substring(0, 10);
        if (current.length > countLimit) {
          result.add(
            AlertEvent(
              'anomaly:frequency:$key',
              'Un rythme inhabituel',
              '${current.length} dépenses aujourd’hui, contre une médiane de ${median(dailyCounts).toStringAsFixed(1)} par jour sur ${dailyCounts.length} jours antérieurs. Seuil de vigilance : $countLimit.',
              'anomaly',
              now,
            ),
          );
        }
        if (dailyAmounts.length >= 7) {
          final center = median(dailyAmounts);
          final mad = median(
            dailyAmounts.map((v) => (v - center).abs().round()).toList(),
          );
          final threshold = math
              .max(center * 3, center + 3 * 1.4826 * mad)
              .round();
          final total = current.fold(0, (s, t) => s + t.amount);
          if (total > threshold) {
            result.add(
              AlertEvent(
                'anomaly:day:$key',
                'Une journée au-dessus de vos habitudes',
                '${ledger.money(total)} dépensés aujourd’hui, au-delà du seuil de ${ledger.money(threshold)} calculé sur ${dailyAmounts.length} jours d’achats antérieurs.',
                'anomaly',
                now,
              ),
            );
          }
        }
      }
    }
    return result;
  }
}
