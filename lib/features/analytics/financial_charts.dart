import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../data/models.dart';

class SpendingLine extends StatelessWidget {
  const SpendingLine({
    super.key,
    required this.values,
    required this.labels,
    this.prediction,
    this.height = 180,
  });
  final List<int> values;
  final List<String> labels;
  final int? prediction;
  final double height;
  @override
  Widget build(BuildContext context) {
    if (values.isEmpty || values.every((v) => v == 0) && prediction == null) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.show_chart_rounded, color: Palette.violet, size: 26),
                SizedBox(height: 12),
                Text(
                  'Vos dépenses dessineront cette courbe.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Palette.muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final points = values.indexed
        .map((v) => FlSpot(v.$1.toDouble(), v.$2 / 1000))
        .toList();
    final maxX = (values.length - (prediction == null ? 1 : 0))
        .clamp(1, 10000)
        .toDouble();
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: 0,
          minX: 0,
          maxX: maxX,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Theme.of(context).dividerColor.withValues(alpha: .6),
              strokeWidth: 1,
              dashArray: [4, 5],
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 43,
                getTitlesWidget: (v, _) => Text(
                  NumberFormat.compact(locale: 'fr').format(v),
                  style: const TextStyle(color: Palette.muted, fontSize: 9),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: (values.length / 5).ceilToDouble().clamp(1, 100),
                getTitlesWidget: (v, _) {
                  final i = v.round();
                  final label = i >= 0 && i < labels.length
                      ? labels[i]
                      : prediction != null && i == values.length
                      ? 'Prévu'
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      label,
                      style: const TextStyle(color: Palette.muted, fontSize: 9),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map(
                    (s) => LineTooltipItem(
                      s.y.toStringAsFixed(3),
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: points,
              isCurved: true,
              preventCurveOverShooting: true,
              color: Palette.violet,
              barWidth: 3,
              dotData: FlDotData(show: values.length < 8),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Palette.purple.withValues(alpha: .24),
                    Palette.purple.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            if (prediction != null && points.isNotEmpty)
              LineChartBarData(
                spots: [
                  points.last,
                  FlSpot(values.length.toDouble(), prediction! / 1000),
                ],
                color: Palette.mint,
                barWidth: 2,
                dashArray: [5, 5],
                dotData: const FlDotData(show: true),
              ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
      ),
    );
  }
}

class CategoryDistribution extends StatelessWidget {
  const CategoryDistribution({
    super.key,
    required this.ledger,
    required this.totals,
  });
  final Ledger ledger;
  final Map<String, int> totals;
  @override
  Widget build(BuildContext context) {
    final entries = totals.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold(0, (s, e) => s + e.value);
    if (total == 0) {
      return const EmptyState(
        'Tout reste à découvrir',
        'La répartition apparaîtra après votre première dépense.',
        icon: Icons.donut_small_rounded,
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  centerSpaceRadius: 53,
                  sectionsSpace: 4,
                  startDegreeOffset: -90,
                  sections: entries
                      .map(
                        (e) => PieChartSectionData(
                          value: e.value.toDouble(),
                          radius: 16,
                          color: Color(ledger.category(e.key).color),
                          showTitle: false,
                        ),
                      )
                      .toList(),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Eyebrow('Dépenses'),
                  const SizedBox(height: 7),
                  Text(
                    ledger.money(total, compact: true),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (final e in entries.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: Color(ledger.category(e.key).color),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    ledger.category(e.key).name,
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                Text(
                  '${(e.value * 100 / total).round()} %',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class IncomeExpenseBars extends StatelessWidget {
  const IncomeExpenseBars({
    super.key,
    required this.incomes,
    required this.expenses,
    required this.labels,
  });
  final List<int> incomes, expenses;
  final List<String> labels;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 200,
    child: BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  v.toInt() < labels.length ? labels[v.toInt()] : '',
                  style: const TextStyle(fontSize: 9, color: Palette.muted),
                ),
              ),
            ),
          ),
        ),
        barGroups: List.generate(
          incomes.length,
          (i) => BarChartGroupData(
            x: i,
            barsSpace: 5,
            barRods: [
              BarChartRodData(
                toY: incomes[i] / 1000,
                color: Palette.mint,
                width: 9,
                borderRadius: BorderRadius.circular(3),
              ),
              BarChartRodData(
                toY: expenses[i] / 1000,
                color: Palette.purple,
                width: 9,
                borderRadius: BorderRadius.circular(3),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
