import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor.dart';
import '../../data/models.dart';
import '../../data/repositories/ledger_repository.dart';

class SavingsPage extends StatelessWidget {
  const SavingsPage({super.key});
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      final now = DateTime.now();
      Future<void> edit([SavingsGoal? goal]) => showEditor(
        context,
        title: goal == null
            ? 'Donnez vie à un projet'
            : 'Modifier mon objectif',
        currency: ledger.profile.currency,
        fields: [
          FieldSpec('name', 'Nom du projet', initial: goal?.name ?? ''),
          FieldSpec(
            'target',
            'Montant à atteindre (${ledger.profile.currency})',
            money: true,
            initial: goal == null
                ? ''
                : Money.input(goal.target, currency: ledger.profile.currency),
          ),
          FieldSpec(
            'date',
            'Date cible',
            date: true,
            initial: (goal?.date ?? monthShift(now, 6)).toIso8601String(),
            validator: (v) => DateTime.parse(v).isBefore(monthStart(now))
                ? 'Choisissez une date actuelle ou future.'
                : null,
          ),
        ],
        onSave: (v) => ref
            .read(ledgerProvider.notifier)
            .mutate(
              (r) => r.saveGoal(
                SavingsGoal(
                  goal?.id ?? LedgerRepository.uuid.v4(),
                  v['name']!,
                  Money.parse(v['target']!, currency: ledger.profile.currency),
                  DateTime.parse(v['date']!),
                ),
              ),
            ),
      );
      Future<void> contribute(SavingsGoal goal, bool withdraw) => showEditor(
        context,
        title: withdraw
            ? 'Retirer une réservation'
            : 'Un pas de plus vers votre projet',
        description: withdraw
            ? 'Cet argent redevient disponible. Votre solde total ne change pas.'
            : 'Vous réservez une partie du solde existant. Ce transfert n’est ni une dépense, ni un nouveau revenu.',
        currency: ledger.profile.currency,
        fields: [
          FieldSpec(
            'amount',
            'Montant (${ledger.profile.currency})',
            money: true,
            helper: withdraw
                ? 'Réservé : ${ledger.money(ledger.saved(goal.id))}'
                : 'Disponible : ${ledger.money(ledger.available(now))}',
          ),
        ],
        onSave: (v) => ref
            .read(ledgerProvider.notifier)
            .mutate(
              (r) => r.contribute(
                goal.id,
                Money.parse(v['amount']!, currency: ledger.profile.currency) *
                    (withdraw ? -1 : 1),
                DateTime.now(),
              ),
            ),
      );
      return ContentPage(
        children: [
          PageHeading(
            'Vos envies ont de l’avenir',
            'Un projet. Des petits pas. Une vraie progression.',
            action: FilledButton.icon(
              onPressed: edit,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nouvel objectif'),
            ),
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Épargne réservée à vos projets'),
                const SizedBox(height: 14),
                Text(
                  ledger.money(ledger.reserved),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: Palette.violet,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Solde total : ${ledger.money(ledger.balance(now))} · Disponible : ${ledger.money(ledger.available(now))}',
                  style: const TextStyle(
                    color: Palette.muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                if (ledger.available(now) < 0)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      'Vos dépenses dépassent le solde non réservé. Retirez une réservation ou rééquilibrez votre registre.',
                      style: TextStyle(color: Palette.rose, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (ledger.goals.isEmpty)
            Panel(
              child: EmptyState(
                'Et si vous commenciez aujourd’hui ?',
                'Un voyage, un ordinateur ou une réserve de sécurité. Choisissez votre prochaine destination.',
                icon: Icons.flag_outlined,
                action: FilledButton(
                  onPressed: edit,
                  child: const Text('Créer mon premier objectif'),
                ),
              ),
            ),
          for (final goal in ledger.goals)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Palette.violet.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.flag_outlined,
                            color: Palette.violet,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'D’ici le ${DateFormat.yMMMMd('fr').format(goal.date)}',
                                style: const TextStyle(
                                  color: Palette.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Gérer cet objectif',
                          onSelected: (v) async {
                            if (v == 'edit') {
                              await edit(goal);
                              return;
                            }
                            if (v == 'history') {
                              final records =
                                  ledger.contributions
                                      .where((c) => c.goalId == goal.id)
                                      .toList()
                                    ..sort((a, b) => b.date.compareTo(a.date));
                              await showInformation(
                                context,
                                'Historique · ${goal.name}',
                                records.isEmpty
                                    ? 'Aucun mouvement pour cet objectif.'
                                    : records
                                          .map(
                                            (c) =>
                                                '${DateFormat.yMd('fr').add_Hm().format(c.date)} · ${c.amount > 0 ? '+' : '−'} ${ledger.money(c.amount.abs())}',
                                          )
                                          .join('\n\n'),
                              );
                              return;
                            }
                            if (await confirm(
                                  context,
                                  'Supprimer cet objectif ?',
                                  'Les réservations seront libérées. Le solde total restera identique.',
                                ) &&
                                context.mounted) {
                              await attempt(
                                context,
                                () => ref
                                    .read(ledgerProvider.notifier)
                                    .mutate((r) => r.deleteGoal(goal.id)),
                              );
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Modifier'),
                            ),
                            PopupMenuItem(
                              value: 'history',
                              child: Text('Historique des mouvements'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Supprimer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Text(
                          ledger.money(ledger.saved(goal.id)),
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${(ledger.saved(goal.id) * 100 / goal.target).round()} %',
                          style: const TextStyle(
                            color: Palette.violet,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 550),
                      tween: Tween(
                        begin: 0,
                        end: (ledger.saved(goal.id) / goal.target).clamp(0, 1),
                      ),
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        color: Palette.violet,
                        backgroundColor: Palette.violet.withValues(alpha: .1),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Objectif : ${ledger.money(goal.target)} · Suggestion : ${ledger.money(goal.monthlySuggested(ledger.saved(goal.id), now))}/mois',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Palette.muted,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: () => contribute(goal, false),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Réserver'),
                        ),
                        OutlinedButton(
                          onPressed: ledger.saved(goal.id) > 0
                              ? () => contribute(goal, true)
                              : null,
                          child: const Text('Retirer'),
                        ),
                      ],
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
