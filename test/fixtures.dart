import 'package:moneymind/data/models.dart';

final testNow = DateTime(2026, 11, 23, 12);
Entry expense(
  String id,
  int amount, {
  DateTime? date,
  String category = 'food',
  String kind = 'expense',
  bool planned = false,
  bool recurring = false,
}) => Entry(
  id: id,
  amount: amount,
  kind: kind,
  categoryId: category,
  date: date ?? testNow,
  description: 'Opération $id',
  planned: planned,
  recurring: recurring,
);

Ledger historical(List<int> amounts, {List<Entry> extra = const []}) => Ledger(
  profile: const Profile(name: 'Amira', onboarded: true),
  entries: [
    for (final pair in amounts.indexed)
      expense(
        'history-${pair.$1}',
        pair.$2,
        date: DateTime(2026, 11 - amounts.length + pair.$1, 5),
      ),
    ...extra,
  ],
);
