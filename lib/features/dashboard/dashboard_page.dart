import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor.dart';
import '../../data/models.dart';
import '../../intelligence/forecasting/forecaster.dart';
import '../../intelligence/recommendations/insights.dart';
import '../../intelligence/scoring/health_score.dart';
import '../analytics/financial_charts.dart';
import '../transactions/entry_editor.dart';
import '../transactions/transactions_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      final now = DateTime.now();
      final income = ledger.sum(now, now, expense: false),
          expense = ledger.sum(now, now);
      final forecast = Forecaster.predict(ledger, now);
      final score = HealthScore.calculate(ledger, now);
      final insights = Insights.generate(ledger, now);
      final daily = List.generate(
        now.day,
        (i) => ledger
            .actual(now)
            .where(
              (t) =>
                  t.isExpense &&
                  t.date.year == now.year &&
                  t.date.month == now.month &&
                  t.date.day <= i + 1,
            )
            .fold(0, (s, t) => s + t.amount),
      );
      final budgets = ledger.budgets.where(
        (b) => b.month == '${now.year}-${now.month.toString().padLeft(2, '0')}',
      );
      final budgetLimit = budgets.fold(0, (s, b) => s + b.limit);
      final budgetSpent = budgets.fold(
        0,
        (s, b) => s + ledger.sum(now, now, category: b.categoryId),
      );
      return RefreshIndicator(
        onRefresh: () => ref.read(ledgerProvider.notifier).reload(),
        child: ContentPage(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Eyebrow('Un regard plus clair sur demain'),
                ),
                if (MediaQuery.sizeOf(context).width > 600)
                  Text(
                    DateFormat('EEEE d MMMM yyyy', 'fr').format(now),
                    style: const TextStyle(color: Palette.muted, fontSize: 11),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            PageHeading(
              'Bonjour, ${ledger.profile.name.split(' ').first}.',
              'Votre argent avance. Vos projets aussi.',
              action: FilledButton.icon(
                onPressed: () => showEntryEditor(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nouvelle opération'),
              ),
            ),
            ResponsivePair(
              ratio: 1.9,
              first: _BalanceCard(
                ledger: ledger,
                income: income,
                expense: expense,
              ),
              second: _HealthCard(score: score),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, box) => Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final item in [
                    (
                      'Revenus du mois',
                      income,
                      Icons.south_west_rounded,
                      Palette.mint,
                    ),
                    (
                      'Dépenses du mois',
                      expense,
                      Icons.north_east_rounded,
                      Palette.rose,
                    ),
                    (
                      'Épargne nette du mois',
                      income - expense,
                      Icons.savings_outlined,
                      Palette.violet,
                    ),
                    (
                      'Budgets restants',
                      budgetLimit - budgetSpent,
                      Icons.donut_small_rounded,
                      const Color(0xFF8FC8FF),
                    ),
                  ])
                    SizedBox(
                      width: box.maxWidth >= 760
                          ? (box.maxWidth - 36) / 4
                          : (box.maxWidth - 12) / 2,
                      child: Panel(
                        padding: 18,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: item.$4.withValues(alpha: .12),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    item.$3,
                                    color: item.$4,
                                    size: 16,
                                  ),
                                ),
                                const Spacer(),
                                const Icon(
                                  Icons.more_horiz_rounded,
                                  size: 18,
                                  color: Palette.muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Text(
                              item.$1,
                              style: const TextStyle(
                                color: Palette.muted,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              alignment: Alignment.centerLeft,
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.$1 == 'Budgets restants' &&
                                        budgetLimit == 0
                                    ? 'À définir'
                                    : ledger.money(item.$2),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 23,
                                  letterSpacing: -.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _QuickAction(
                  'Scanner un reçu',
                  Icons.document_scanner_outlined,
                  '/scanner',
                ),
                _QuickAction(
                  'Simuler le futur',
                  Icons.hub_outlined,
                  '/simulator',
                  accent: true,
                ),
                _QuickAction('Mes objectifs', Icons.flag_outlined, '/savings'),
                _QuickAction('Mes budgets', Icons.tune_rounded, '/budgets'),
                _QuickAction(
                  'Récurrents',
                  Icons.autorenew_rounded,
                  '/recurring',
                ),
              ],
            ),
            const SizedBox(height: 26),
            ResponsivePair(
              ratio: 1.9,
              first: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionTitle(
                      'Le rythme de vos dépenses',
                      subtitle:
                          'Cumul réel · ${DateFormat.yMMMM('fr').format(now)} · ${ledger.profile.currency}',
                      trailing: const Icon(
                        Icons.show_chart_rounded,
                        color: Palette.violet,
                        size: 22,
                      ),
                    ),
                    SpendingLine(
                      values: daily,
                      labels: List.generate(now.day, (i) => '${i + 1}'),
                      height: 180,
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      children: [
                        Icon(Icons.circle, color: Palette.violet, size: 6),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Dépenses comptabilisées',
                            style: TextStyle(
                              color: Palette.muted,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              second: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 20,
                          color: Palette.violet,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Eyebrow(
                            'Le regard MoneyMind',
                            color: Palette.violet,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Un petit déclic,\nun grand pas.',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                        letterSpacing: -.6,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      insights.first,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Palette.muted,
                        height: 1.8,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextButton(
                      onPressed: () => context.go('/coach'),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      child: const Text('Explorer avec mon coach  ›'),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Analyse locale · règles explicables',
                      style: TextStyle(fontSize: 9, color: Palette.muted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ResponsivePair(
              ratio: 1.9,
              first: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionTitle(
                      'Derniers mouvements',
                      trailing: TextButton(
                        onPressed: () => context.go('/transactions'),
                        child: const Text(
                          'Tout voir',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                    if (ledger.actual(now).isEmpty)
                      const EmptyState(
                        'Faisons le premier pas',
                        'Ajoutez vos premières opérations pour donner vie à votre tableau de bord.',
                      ),
                    for (final entry in ledger.actual(now).take(4))
                      TransactionTile(
                        entry: entry,
                        ledger: ledger,
                        onTap: () => showEntryEditor(context, entry: entry),
                      ),
                  ],
                ),
              ),
              second: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionTitle(
                      'Chaque projet se rapproche',
                      subtitle: 'Votre épargne réservée',
                    ),
                    if (ledger.goals.isEmpty)
                      const Text(
                        'Un ordinateur, un voyage, un peu de sérénité… Donnez un nom à votre prochain projet.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Palette.muted,
                          height: 1.7,
                        ),
                      ),
                    for (final goal in ledger.goals.take(2)) ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.flag_outlined,
                            color: Palette.violet,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              goal.name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: 0,
                          end: (ledger.saved(goal.id) / goal.target).clamp(
                            0,
                            1,
                          ),
                        ),
                        duration: const Duration(milliseconds: 600),
                        builder: (context, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(8),
                          color: Palette.violet,
                          backgroundColor: Palette.violet.withValues(
                            alpha: .12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${ledger.money(ledger.saved(goal.id))} / ${ledger.money(goal.target)}',
                        style: const TextStyle(
                          color: Palette.muted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    TextButton(
                      onPressed: () => context.go('/savings'),
                      child: const Text(
                        'Voir mes objectifs  ›',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            ResponsivePair(
              first: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionTitle(
                      'Un temps d’avance',
                      subtitle: 'Prévision du mois prochain',
                    ),
                    Text(
                      forecast.estimate == null
                          ? 'Encore un peu d’historique'
                          : ledger.money(forecast.estimate!),
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: Palette.violet,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      forecast.sufficient
                          ? 'Moyenne mobile pondérée de ${forecast.values.length} mois complets. Une estimation, pas une certitude.'
                          : 'Il faut au moins 3 mois complets de dépenses pour calculer une prévision.',
                      style: const TextStyle(
                        color: Palette.muted,
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.go('/analytics'),
                      child: const Text('Comprendre mes prévisions  ›'),
                    ),
                  ],
                ),
              ),
              second: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionTitle(
                      'À l’horizon',
                      subtitle: 'Prochains paiements récurrents',
                    ),
                    if (ledger.recurring.isEmpty)
                      const Text(
                        'Ajoutez vos abonnements pour anticiper vos prochaines échéances.',
                        style: TextStyle(
                          color: Palette.muted,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    for (final payment in ledger.recurring.take(2))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.autorenew_rounded,
                              color: Palette.violet,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    payment.name,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    DateFormat(
                                      'dd MMM',
                                      'fr',
                                    ).format(payment.nextDate),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Palette.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              ledger.money(payment.amount),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    TextButton(
                      onPressed: () => context.go('/recurring'),
                      child: const Text('Gérer mes récurrents  ›'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Center(
              child: Text(
                'Vos données restent sur votre appareil. Votre avenir vous appartient.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: Palette.muted),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
    },
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.label, this.icon, this.path, {this.accent = false});
  final String label, path;
  final IconData icon;
  final bool accent;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      backgroundColor: accent
          ? Palette.purple.withValues(alpha: .1)
          : Theme.of(context).colorScheme.surface,
      side: BorderSide(
        color: accent
            ? Palette.purple.withValues(alpha: .5)
            : Theme.of(context).dividerColor,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      foregroundColor: accent
          ? Palette.violet
          : Theme.of(context).colorScheme.onSurfaceVariant,
    ),
    onPressed: () => context.go(path),
    icon: Icon(icon, size: 17),
    label: Text(label, style: const TextStyle(fontSize: 11)),
  );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.ledger,
    required this.income,
    required this.expense,
  });
  final Ledger ledger;
  final int income, expense;
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF9365F5), Color(0xFF7341D8), Color(0xFF4B248E)],
      ),
      border: Border.all(color: const Color(0xFFAE8AF4).withValues(alpha: .45)),
    ),
    child: Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _OrbitPainter())),
        Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Eyebrow('Votre solde total', color: Color(0xFFEBDBFF)),
                  Spacer(),
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    color: Color(0xFFEBDBFF),
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  ledger.money(ledger.balance(DateTime.now())),
                  style: const TextStyle(
                    fontSize: 43,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1.5,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Disponible hors objectifs : ${ledger.money(ledger.available(DateTime.now()))}',
                style: const TextStyle(color: Color(0xFFE2CEFF), fontSize: 11),
              ),
              const SizedBox(height: 28),
              const Divider(color: Color(0x55D6BDFF)),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    size: 14,
                    color: Color(0xFFE2CEFF),
                  ),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: Text(
                      'Vos finances, en toute confidentialité',
                      style: TextStyle(color: Color(0xFFE2CEFF), fontSize: 10),
                    ),
                  ),
                  Text(
                    ledger.profile.currency,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(
        Offset(size.width * .92, size.height * .9),
        65 + i * 24,
        paint,
      );
    }
    canvas.drawCircle(
      Offset(size.width * .8, size.height * .2),
      4,
      Paint()..color = Colors.white.withValues(alpha: .25),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.score});
  final HealthScore score;
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        const Row(
          children: [
            Eyebrow('Santé financière'),
            Spacer(),
            Icon(
              Icons.favorite_border_rounded,
              size: 16,
              color: Palette.violet,
            ),
          ],
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: 118,
          height: 118,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: (score.score ?? 0) / 100),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: value,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: score.score != null && score.score! >= 70
                        ? Palette.mint
                        : Palette.violet,
                    backgroundColor: Palette.violet.withValues(alpha: .1),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      score.score == null
                          ? '—'
                          : '${math.min(100, (value * 100).round())}',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                    const Text(
                      'SUR 100',
                      style: TextStyle(
                        color: Palette.muted,
                        fontSize: 8,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          score.score == null
              ? 'Écrivons la suite ensemble'
              : score.score! >= 70
              ? 'Vous êtes sur la bonne voie'
              : 'Chaque petit pas compte',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        TextButton(
          onPressed: () => showInformation(
            context,
            'Votre score, expliqué',
            'Ce score éducatif utilise uniquement votre registre. Les facteurs sans données sont exclus et les poids restants sont renormalisés. Ce n’est pas une notation bancaire.\n\n${score.factors.map((f) => '${f.label} · poids ${f.weight} % · ${f.value == null ? 'données insuffisantes' : '${(f.value! * 100).round()}/100'}\n${f.explanation}').join('\n\n')}',
          ),
          child: const Text(
            'Comprendre mon score  ›',
            style: TextStyle(fontSize: 10),
          ),
        ),
      ],
    ),
  );
}
