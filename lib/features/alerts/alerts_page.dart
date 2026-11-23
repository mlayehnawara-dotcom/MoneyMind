import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});
  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  bool archived = false;
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      final alerts = ledger.alerts
          .where((a) => archived || a.status == 'new')
          .toList();
      return ContentPage(
        children: [
          PageHeading(
            'Les détails qui méritent votre attention',
            'Budgets, échéances et dépenses inhabituelles.',
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Inclure les alertes traitées',
              style: TextStyle(fontSize: 13),
            ),
            value: archived,
            onChanged: (v) => setState(() => archived = v),
          ),
          const SizedBox(height: 16),
          if (alerts.isEmpty)
            const Panel(
              child: EmptyState(
                'L’esprit tranquille',
                'Aucune nouvelle alerte pour le moment. Les contrôles s’actualisent à l’ouverture et après vos modifications.',
                icon: Icons.notifications_none_rounded,
              ),
            ),
          for (final alert in alerts)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          alert.type == 'anomaly'
                              ? Icons.manage_search_rounded
                              : alert.type == 'goal'
                              ? Icons.flag_outlined
                              : Icons.notifications_active_outlined,
                          color: Palette.violet,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            alert.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          DateFormat('dd/MM', 'fr').format(alert.date),
                          style: const TextStyle(
                            color: Palette.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      alert.body,
                      style: const TextStyle(
                        color: Palette.muted,
                        height: 1.7,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (alert.status == 'new')
                      Wrap(
                        spacing: 8,
                        children: [
                          if (alert.type == 'anomaly')
                            TextButton(
                              onPressed: () => attempt(
                                context,
                                () => ref
                                    .read(ledgerProvider.notifier)
                                    .mutate(
                                      (r) => r.setAlertStatus(
                                        alert.id,
                                        'confirmed',
                                      ),
                                    ),
                              ),
                              child: const Text('J’ai vérifié cette dépense'),
                            ),
                          TextButton(
                            onPressed: () => attempt(
                              context,
                              () => ref
                                  .read(ledgerProvider.notifier)
                                  .mutate(
                                    (r) =>
                                        r.setAlertStatus(alert.id, 'dismissed'),
                                  ),
                            ),
                            child: const Text('Ignorer'),
                          ),
                        ],
                      )
                    else
                      Text(
                        alert.status == 'confirmed'
                            ? 'Vérifiée par vous'
                            : 'Traitée / ignorée',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Palette.violet,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'Une opération inhabituelle n’est pas une preuve de fraude. MoneyMind utilise des seuils statistiques transparents.',
            style: TextStyle(color: Palette.muted, fontSize: 11, height: 1.6),
          ),
        ],
      );
    },
  );
}
