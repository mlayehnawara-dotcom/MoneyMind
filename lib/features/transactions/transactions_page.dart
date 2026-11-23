import 'package:flutter/material.dart';

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../data/models.dart';
import 'entry_editor.dart';

class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});
  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  String _search = '', _kind = 'all', _category = 'all', _sort = 'date';
  DateTime? _month;
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      final entries =
          ledger.entries
              .where(
                (t) =>
                    ('${t.description} ${t.merchant} ${ledger.category(t.categoryId).name}')
                        .toLowerCase()
                        .contains(_search.toLowerCase()) &&
                    (_kind == 'all' ||
                        (_kind == 'planned'
                            ? t.planned
                            : t.kind == _kind && !t.planned)) &&
                    (_category == 'all' || t.categoryId == _category) &&
                    (_month == null || inMonth(t.date, _month!)),
              )
              .toList()
            ..sort(
              (a, b) => _sort == 'amount'
                  ? b.amount.compareTo(a.amount)
                  : b.date.compareTo(a.date),
            );
      final groups = <String, List<Entry>>{};
      for (final t in entries) {
        groups.putIfAbsent(monthKey(t.date), () => []).add(t);
      }
      return ContentPage(
        children: [
          PageHeading(
            'Votre argent en mouvement',
            'Tous les détails. Une seule vue.',
            action: FilledButton.icon(
              onPressed: () => showEntryEditor(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Ajouter'),
            ),
          ),
          TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              hintText: 'Rechercher une opération, un commerçant…',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final pair in [
                ('all', 'Tout'),
                ('expense', 'Dépenses'),
                ('income', 'Revenus'),
                ('planned', 'Planifiées'),
              ])
                ChoiceChip(
                  label: Text(pair.$2),
                  selected: _kind == pair.$1,
                  onSelected: (_) => setState(() => _kind = pair.$1),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: 'all',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Catégorie',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem(value: 'all', child: Text('Toutes')),
                    ...ledger.categories.map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    ),
                  ],
                  onChanged: (v) => setState(() => _category = v ?? 'all'),
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  initialValue: 'date',
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Trier par',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'date',
                      child: Text('Plus récentes'),
                    ),
                    DropdownMenuItem(
                      value: 'amount',
                      child: Text('Montant décroissant'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _sort = v!),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _month ?? DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (date != null) setState(() => _month = date);
                },
                icon: const Icon(Icons.calendar_month_outlined, size: 16),
                label: Text(
                  _month == null
                      ? 'Tous les mois'
                      : DateFormat.yMMMM('fr').format(_month!),
                ),
              ),
              if (_month != null)
                IconButton(
                  tooltip: 'Tous les mois',
                  onPressed: () => setState(() => _month = null),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(
                  '${entries.length} opération${entries.length > 1 ? 's' : ''}',
                  subtitle:
                      'Total des dépenses filtrées : ${ledger.money(entries.where((t) => t.isExpense && !t.planned && !t.date.isAfter(DateTime.now())).fold(0, (s, t) => s + t.amount))}',
                ),
                if (entries.isEmpty)
                  const EmptyState(
                    'Une page toute neuve',
                    'Ajoutez une opération ou ajustez vos filtres pour retrouver votre historique.',
                    icon: Icons.swap_horiz_rounded,
                  ),
                for (final group in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 12),
                    child: Eyebrow(
                      DateFormat.yMMMM('fr')
                          .format(DateTime.parse('${group.key}-01')),
                    ),
                  ),
                  for (final entry in group.value)
                    TransactionTile(
                      entry: entry,
                      ledger: ledger,
                      onTap: () => _details(context, entry, ledger),
                    ),
                ],
              ],
            ),
          ),
        ],
      );
    },
  );

  Future<void> _details(
    BuildContext context,
    Entry entry,
    Ledger ledger,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CategoryBadge(ledger.category(entry.categoryId)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      entry.description,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                ledger.money(entry.amount),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${DateFormat.yMMMMd('fr').add_Hm().format(entry.date)} · ${entry.payment}',
              ),
              if (entry.merchant.isNotEmpty) Text(entry.merchant),
              if (entry.planned)
                const Text(
                  'Planifiée · non comptabilisée',
                  style: TextStyle(color: Palette.violet),
                ),
              if (entry.recurring) const Text('Opération récurrente'),
              if (entry.receipt != null)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(entry.receipt!),
                      height: 220,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Text(
                        'Image du reçu indisponible sur cet appareil.',
                        style: TextStyle(fontSize: 12, color: Palette.muted),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  showEntryEditor(context, entry: entry);
                },
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Modifier'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  if (!await confirm(
                    sheetContext,
                    'Supprimer cette opération ?',
                    'Le solde, les analyses et les budgets seront recalculés.',
                  )) {
                    return;
                  }
                  if (!sheetContext.mounted) return;
                  final ok = await attempt(
                    sheetContext,
                    () => ref
                        .read(ledgerProvider.notifier)
                        .mutate((r) => r.deleteEntry(entry.id)),
                  );
                  if (ok && sheetContext.mounted) Navigator.pop(sheetContext);
                },
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Supprimer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.entry,
    required this.ledger,
    this.onTap,
  });
  final Entry entry;
  final Ledger ledger;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          CategoryBadge(ledger.category(entry.categoryId)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${ledger.category(entry.categoryId).name} · ${entry.planned ? 'Planifiée' : DateFormat('dd MMM', 'fr').format(entry.date)}',
                  style: const TextStyle(fontSize: 10, color: Palette.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${entry.isExpense ? '−' : '+'} ${ledger.money(entry.amount)}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: entry.planned
                  ? Palette.violet
                  : entry.isExpense
                  ? null
                  : Palette.mint,
            ),
          ),
          if (onTap != null)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Icon(Icons.chevron_right, size: 16, color: Palette.muted),
            ),
        ],
      ),
    ),
  );
}
