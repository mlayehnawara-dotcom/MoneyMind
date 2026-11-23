import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../core/widgets/editor.dart';
import '../../data/models.dart';
import '../../data/repositories/ledger_repository.dart';

class RecurringPage extends StatelessWidget {
  const RecurringPage({super.key});
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      Future<void> edit([RecurringPayment? payment]) => showEditor(
        context,
        title: 'Paiement mensuel',
        currency: ledger.profile.currency,
        description: 'Un rappel mensuel. Chaque paiement doit être explicitement confirmé pour être comptabilisé.',
        fields: [
          FieldSpec('name', 'Nom du paiement', initial: payment?.name ?? ''),
          FieldSpec(
            'amount',
            'Montant (${ledger.profile.currency})',
            money: true,
            initial: payment == null
                ? ''
                : Money.input(
                    payment.amount,
                    currency: ledger.profile.currency,
                  ),
          ),
          FieldSpec(
            'category',
            'Catégorie',
            initial: payment?.categoryId ?? 'subscriptions',
            options: {for (final c in ledger.categories) c.id: c.name},
          ),
          FieldSpec(
            'date',
            'Prochaine échéance',
            date: true,
            initial:
                (payment?.nextDate ??
                        DateTime.now().add(const Duration(days: 1)))
                    .toIso8601String(),
          ),
        ],
        onSave: (v) => ref
            .read(ledgerProvider.notifier)
            .mutate(
              (r) => r.saveRecurring(
                RecurringPayment(
                  payment?.id ?? LedgerRepository.uuid.v4(),
                  v['name']!,
                  v['category']!,
                  Money.parse(v['amount']!, currency: ledger.profile.currency),
                  DateTime.parse(v['date']!),
                  DateTime.parse(v['date']!).day,
                ),
              ),
            ),
      );
      return ContentPage(
        children: [
          PageHeading(
            'Plus aucune échéance oubliée',
            'Abonnements et charges mensuelles, au même endroit.',
            action: FilledButton.icon(
              onPressed: edit,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Ajouter'),
            ),
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Charges mensuelles configurées'),
                const SizedBox(height: 14),
                Text(
                  ledger.money(
                    ledger.recurring.fold(0, (s, p) => s + p.amount),
                  ),
                  style: const TextStyle(
                    fontSize: 30,
                    color: Palette.violet,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (ledger.recurring.isEmpty)
            const Panel(
              child: EmptyState(
                'Anticipez en toute sérénité',
                'Ajoutez un loyer, un abonnement ou une facture récurrente.',
                icon: Icons.autorenew_rounded,
              ),
            ),
          for (final p in ledger.recurring)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CategoryBadge(ledger.category(p.categoryId)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Échéance : ${DateFormat.yMMMMd('fr').format(p.nextDate)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Palette.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          ledger.money(p.amount),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton(
                          onPressed: p.nextDate.isAfter(DateTime.now())
                              ? null
                              : () async {
                                  if (await confirm(
                                        context,
                                        'Comptabiliser ce paiement ?',
                                        '${ledger.money(p.amount)} seront ajoutés aux dépenses à la date d’échéance. La prochaine échéance sera décalée d’un mois.',
                                      ) &&
                                      context.mounted) {
                                    await attempt(
                                      context,
                                      () => ref
                                          .read(ledgerProvider.notifier)
                                          .mutate(
                                            (r) => r.payRecurring(
                                              p.id,
                                              DateTime.now(),
                                            ),
                                          ),
                                      success: 'Paiement comptabilisé.',
                                    );
                                  }
                                },
                          child: const Text('Confirmer le paiement'),
                        ),
                        OutlinedButton(
                          onPressed: () => edit(p),
                          child: const Text('Modifier'),
                        ),
                        IconButton(
                          tooltip: 'Supprimer le rappel',
                          onPressed: () async {
                            if (await confirm(
                                  context,
                                  'Supprimer ce rappel ?',
                                  'Les paiements déjà comptabilisés seront conservés.',
                                ) &&
                                context.mounted) {
                              await attempt(
                                context,
                                () => ref
                                    .read(ledgerProvider.notifier)
                                    .mutate((r) => r.deleteRecurring(p.id)),
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_outline_rounded),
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
