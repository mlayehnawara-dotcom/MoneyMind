import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor.dart';
import '../../intelligence/forecasting/forecaster.dart';
import '../../intelligence/scoring/health_score.dart';
import 'financial_charts.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});
  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  int period = 3;
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      final now = DateTime.now();
      final months = List.generate(
        period,
        (i) => monthShift(now, i - period + 1),
      );
      final labels = months
          .map((m) => DateFormat('MMM', 'fr').format(m))
          .toList();
      final incomes = months
          .map((m) => ledger.sum(m, now, expense: false))
          .toList();
      final expenses = months.map((m) => ledger.sum(m, now)).toList();
      final totals = {
        for (final c in ledger.categories)
          c.id: months.fold(
            0,
            (s, m) => s + ledger.sum(m, now, category: c.id),
          ),
      };
      final forecast = Forecaster.predict(ledger, now);
      final health = months.map((m) {
        final end = DateTime(
          m.year,
          m.month + 1,
        ).subtract(const Duration(microseconds: 1));
        return HealthScore.calculate(
          ledger,
          end.isAfter(now) ? now : end,
        ).score;
      }).toList();
      return ContentPage(
        children: [
          const PageHeading(
            'Comprendre aujourd’hui. Anticiper demain.',
            'Des données réelles. Des décisions plus éclairées.',
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final p in [(1, 'Ce mois'), (3, '3 mois'), (12, '12 mois')])
                ChoiceChip(
                  label: Text(p.$2),
                  selected: period == p.$1,
                  onSelected: (_) => setState(() => period = p.$1),
                ),
            ],
          ),
          const SizedBox(height: 24),
          ResponsivePair(
            ratio: 1.8,
            first: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(
                    'Dépenses mensuelles',
                    subtitle:
                        'Montants comptabilisés · ${ledger.profile.currency} · mois actif partiel',
                  ),
                  SpendingLine(values: expenses, labels: labels),
                ],
              ),
            ),
            second: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle(
                    'Où va votre argent ?',
                    subtitle: 'Répartition sur la période sélectionnée',
                  ),
                  CategoryDistribution(ledger: ledger, totals: totals),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ResponsivePair(
            first: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Revenus & dépenses'),
                  IncomeExpenseBars(
                    incomes: incomes,
                    expenses: expenses,
                    labels: labels,
                  ),
                  const SizedBox(height: 16),
                  const Wrap(
                    spacing: 20,
                    children: [
                      Text(
                        '●  Revenus',
                        style: TextStyle(color: Palette.mint, fontSize: 11),
                      ),
                      Text(
                        '●  Dépenses',
                        style: TextStyle(color: Palette.violet, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            second: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle(
                    'Votre capacité d’épargne',
                    subtitle: 'Revenus moins dépenses · hors réservations d’objectifs',
                  ),
                  for (final e in months.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormat.yMMMM('fr').format(e.$2),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Palette.muted,
                              ),
                            ),
                          ),
                          Text(
                            ledger.money(incomes[e.$1] - expenses[e.$1]),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: incomes[e.$1] >= expenses[e.$1]
                                  ? Palette.mint
                                  : Palette.rose,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(
                  'Le mois prochain, en perspective',
                  subtitle: 'Historique réel en violet · prévision en pointillés verts',
                  trailing: IconButton(
                    tooltip: 'Méthode de prévision',
                    onPressed: () => showInformation(
                      context,
                      'Une prévision qui s’explique',
                      'Nous utilisons une moyenne mobile pondérée sur 3 à 6 mois complets consécutifs. Le mois le plus ancien reçoit le poids 1, puis 2, 3… Les mois sans dépenses à l’intérieur de la période observée valent zéro. Le mois en cours est exclu.\n\nAvec 6 mois, l’erreur absolue moyenne des variations mensuelles est présentée comme un indicateur descriptif d’incertitude. Ce n’est pas un intervalle de confiance probabiliste.\n\nUne saisie incomplète, un achat exceptionnel ou un changement de revenus peut réduire la pertinence de cette estimation.',
                    ),
                    icon: const Icon(Icons.info_outline, size: 20),
                  ),
                ),
                if (!forecast.sufficient)
                  const EmptyState(
                    'Il manque quelques pages à votre histoire',
                    'Au moins 3 mois complets de dépenses sont nécessaires. Aucune prévision n’est inventée.',
                  ),
                if (forecast.sufficient) ...[
                  Text(
                    ledger.money(forecast.estimate!),
                    style: const TextStyle(
                      fontSize: 32,
                      color: Palette.mint,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    forecast.mae == null
                        ? 'Historique limité · incertitude non quantifiée'
                        : 'Variation mensuelle absolue moyenne : ${ledger.money(forecast.mae!)} · indicateur descriptif',
                    style: const TextStyle(color: Palette.muted, fontSize: 11),
                  ),
                  const SizedBox(height: 26),
                  SpendingLine(
                    values: forecast.values,
                    labels: forecast.months
                        .map((m) => DateFormat('MMM', 'fr').format(m))
                        .toList(),
                    prediction: forecast.estimate,
                  ),
                  const SizedBox(height: 24),
                  const Eyebrow('Prévision par catégorie'),
                  const SizedBox(height: 16),
                  for (final category in ledger.categories)
                    Builder(
                      builder: (context) {
                        final prediction = Forecaster.predict(
                          ledger,
                          now,
                          category: category.id,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  category.name,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Text(
                                prediction.sufficient
                                    ? ledger.money(prediction.estimate!)
                                    : 'Historique insuffisant',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: prediction.sufficient
                                      ? Palette.violet
                                      : Palette.muted,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          ResponsivePair(
            first: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle(
                    'Les catégories, en comparaison',
                    subtitle: 'Période sélectionnée / période précédente de même durée',
                  ),
                  for (final c in ledger.categories.where(
                    (c) => totals[c.id]! > 0,
                  ))
                    Builder(
                      builder: (context) {
                        final previous =
                            List.generate(
                              period,
                              (i) => monthShift(now, i - period * 2 + 1),
                            ).fold(
                              0,
                              (s, m) => s + ledger.sum(m, now, category: c.id),
                            );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            children: [
                              CategoryBadge(c),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  c.name,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    ledger.money(totals[c.id]!),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    previous == 0
                                        ? 'Pas de base comparable'
                                        : '${((totals[c.id]! - previous) * 100 / previous).round()} % · mois actif partiel',
                                    style: const TextStyle(
                                      color: Palette.muted,
                                      fontSize: 9,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            second: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle(
                    'Évolution de votre santé financière',
                    subtitle: 'Scores recalculés avec les données disponibles à chaque date',
                  ),
                  for (final e in months.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 70,
                            child: Text(
                              labels[e.$1],
                              style: const TextStyle(
                                fontSize: 11,
                                color: Palette.muted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: (health[e.$1] ?? 0) / 100,
                              color: Palette.violet,
                              backgroundColor: Palette.violet.withValues(
                                alpha: .1,
                              ),
                              minHeight: 5,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            health[e.$1] == null ? '—' : '${health[e.$1]}/100',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  const Text(
                    'Les facteurs sans données sont exclus. Les poids peuvent varier d’un mois à l’autre ; consultez le détail du score sur l’accueil.',
                    style: TextStyle(
                      color: Palette.muted,
                      fontSize: 11,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}
