import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor.dart';
import '../../data/models.dart';
import '../../data/repositories/ledger_repository.dart';

class BudgetsPage extends StatefulWidget {
  const BudgetsPage({super.key});
  @override
  State<BudgetsPage> createState() => _BudgetsPageState();
}

class _BudgetsPageState extends State<BudgetsPage> {
  DateTime month = monthStart(DateTime.now());
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      final budgets = ledger.budgets
          .where((b) => b.month == monthKey(month))
          .toList();
      Future<void> edit([Budget? budget]) async {
        await showEditor(
          context,
          title: budget == null
              ? 'Un budget qui vous ressemble'
              : 'Ajuster ce budget',
          currency: ledger.profile.currency,
          fields: [
            FieldSpec(
              'category',
              'Catégorie',
              initial: budget?.categoryId ?? ledger.categories.first.id,
              options: {for (final c in ledger.categories) c.id: c.name},
            ),
            FieldSpec(
              'limit',
              'Plafond mensuel (${ledger.profile.currency})',
              money: true,
              initial: budget == null
                  ? ''
                  : Money.input(
                      budget.limit,
                      currency: ledger.profile.currency,
                    ),
            ),
            FieldSpec(
              'threshold',
              'Premier seuil d’alerte',
              initial: '${budget?.threshold ?? 70}',
              options: {
                if (budget != null)
                  '${budget.threshold}': '${budget.threshold} %',
                '50': '50 %',
                '70': '70 %',
                '80': '80 %',
                '90': '90 %',
                '100': '100 %',
              },
              helper: 'Les seuils 90 % et 100 % sont également surveillés.',
            ),
          ],
          onSave: (v) => ref
              .read(ledgerProvider.notifier)
              .mutate(
                (r) => r.saveBudget(
                  Budget(
                    budget?.id ?? LedgerRepository.uuid.v4(),
                    v['category']!,
                    monthKey(month),
                    Money.parse(v['limit']!, currency: ledger.profile.currency),
                    threshold: int.parse(v['threshold']!),
                  ),
                ),
              ),
        );
      }

      return ContentPage(
        children: [
          PageHeading(
            'Un cap pour chaque dépense',
            'Des limites choisies. Plus de liberté au quotidien.',
            action: FilledButton.icon(
              onPressed: edit,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Créer un budget'),
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Mois précédent',
                onPressed: () => setState(() => month = monthShift(month, -1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  DateFormat.yMMMM('fr').format(month),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Mois suivant',
                onPressed: () => setState(() => month = monthShift(month, 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (budgets.isEmpty)
            Panel(
              child: EmptyState(
                'À vous de fixer le cap',
                'Commencez par une catégorie. MoneyMind vous alertera lorsque vous approcherez de votre limite.',
                icon: Icons.donut_small_rounded,
                action: FilledButton(
                  onPressed: edit,
                  child: const Text('Mon premier budget'),
                ),
              ),
            ),
          for (final budget in budgets)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Panel(
                child: Builder(
                  builder: (context) {
                    final spent = ledger.sum(
                      month,
                      DateTime.now(),
                      category: budget.categoryId,
                    );
                    final percent = (spent * 100 / budget.limit).round();
                    final color = spent > budget.limit
                        ? Palette.rose
                        : percent >= 70
                        ? const Color(0xFFFFCC80)
                        : Palette.mint;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CategoryBadge(ledger.category(budget.categoryId)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                ledger.category(budget.categoryId).name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Gérer ce budget',
                              onSelected: (v) async {
                                if (v == 'edit') {
                                  await edit(budget);
                                  return;
                                }
                                if (await confirm(
                                      context,
                                      'Supprimer ce budget ?',
                                      'Les transactions de cette catégorie seront conservées.',
                                    ) &&
                                    context.mounted) {
                                  await attempt(
                                    context,
                                    () => ref
                                        .read(ledgerProvider.notifier)
                                        .mutate(
                                          (r) => r.deleteBudget(budget.id),
                                        ),
                                  );
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Modifier'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Supprimer'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Text(
                              ledger.money(spent),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$percent %',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: (spent / budget.limit).clamp(0, 1),
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(8),
                          color: color,
                          backgroundColor: color.withValues(alpha: .1),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${ledger.money(budget.limit - spent)} restants sur ${ledger.money(budget.limit)} · Alerte ${budget.threshold} %',
                          style: const TextStyle(
                            color: Palette.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: 12),
          Panel(
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Palette.violet, size: 20),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Les budgets sont propres à chaque mois. Les opérations planifiées sont exclues des montants utilisés.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Palette.muted,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
