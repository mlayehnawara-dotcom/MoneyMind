import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/widgets/editor.dart';
import '../../data/models.dart';
import '../../data/repositories/ledger_repository.dart';

Future<bool> showEntryEditor(
  BuildContext context, {
  Entry? entry,
  int? suggestedAmount,
  String? suggestedMerchant,
  String? receipt,
  String? categoryId,
  bool planned = false,
}) async {
  final container = ProviderScope.containerOf(context);
  final ledger = container.read(ledgerProvider).asData?.value;
  if (ledger == null) return false;
  final currency = ledger.profile.currency;
  return showEditor(
    context,
    title: entry == null ? 'Nouvelle opération' : 'Modifier l’opération',
    currency: currency,
    description: receipt == null
        ? 'Chaque détail compte. Gardez une vision juste de vos finances.'
        : 'Vérifiez le montant, le commerçant et la catégorie extraits avant de confirmer.',
    fields: [
      FieldSpec(
        'kind',
        'Type d’opération',
        initial: entry?.kind ?? 'expense',
        options: const {'expense': 'Dépense', 'income': 'Revenu'},
      ),
      FieldSpec(
        'amount',
        'Montant ($currency)',
        money: true,
        initial: entry != null
            ? Money.input(entry.amount, currency: currency)
            : suggestedAmount != null
            ? Money.input(suggestedAmount, currency: currency)
            : '',
      ),
      FieldSpec(
        'description',
        'Description',
        initial: entry?.description ?? suggestedMerchant ?? '',
      ),
      FieldSpec(
        'category',
        'Catégorie',
        initial: entry?.categoryId ?? categoryId ?? ledger.categories.first.id,
        options: {for (final c in ledger.categories) c.id: c.name},
      ),
      FieldSpec(
        'date',
        'Date et heure',
        date: true,
        time: true,
        initial: (entry?.date ?? DateTime.now()).toIso8601String(),
      ),
      FieldSpec(
        'payment',
        'Moyen de paiement',
        initial: entry?.payment ?? 'Carte',
        options: const {
          'Carte': 'Carte bancaire',
          'Espèces': 'Espèces',
          'Virement': 'Virement',
          'Autre': 'Autre',
        },
      ),
      FieldSpec(
        'merchant',
        'Commerçant (facultatif)',
        optional: true,
        initial: entry?.merchant ?? suggestedMerchant ?? '',
      ),
      FieldSpec(
        'planned',
        'Statut',
        initial: (entry?.planned ?? planned) ? 'yes' : 'no',
        options: const {
          'no': 'Comptabilisée',
          'yes': 'Planifiée · exclue du solde',
        },
      ),
      FieldSpec(
        'recurring',
        'Récurrence mensuelle',
        initial: (entry?.recurring ?? false) ? 'yes' : 'no',
        options: const {'no': 'Opération unique', 'yes': 'Dépense récurrente'},
        helper: 'Une nouvelle dépense récurrente crée un rappel mensuel. Les paiements suivants sont confirmés manuellement.',
      ),
    ],
    onSave: (values) async {
      final now = DateTime.now();
      final amount = Money.parse(values['amount']!, currency: currency);
      final date = DateTime.parse(values['date']!);
      final recurrent = values['recurring'] == 'yes';
      final isPlanned = values['planned'] == 'yes';
      if (recurrent && (values['kind'] != 'expense' || isPlanned)) {
        throw const FormatException(
          'Les rappels récurrents concernent les dépenses comptabilisées.',
        );
      }
      final record = Entry(
        id: entry?.id ?? LedgerRepository.uuid.v4(),
        amount: amount,
        kind: values['kind']!,
        categoryId: values['category']!,
        date: date,
        description: values['description']!,
        payment: values['payment']!,
        merchant: values['merchant']!,
        receipt: receipt ?? entry?.receipt,
        recurring: recurrent,
        planned: isPlanned,
        occurrence: entry?.occurrence,
      );
      await container
          .read(ledgerProvider.notifier)
          .mutate(
            (repo) => repo.db.transaction(() async {
              await repo.saveEntry(record, now);
              if (recurrent && entry == null) {
                final month = monthShift(date, 1);
                final last = DateTime(month.year, month.month + 1, 0).day;
                await repo.saveRecurring(
                  RecurringPayment(
                    LedgerRepository.uuid.v4(),
                    record.description,
                    record.categoryId,
                    record.amount,
                    DateTime(month.year, month.month, date.day.clamp(1, last)),
                    date.day,
                  ),
                );
              }
            }),
          );
    },
  );
}
