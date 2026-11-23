import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import '../../intelligence/simulation.dart';
import '../transactions/entry_editor.dart';

class SimulatorPage extends StatefulWidget {
  const SimulatorPage({super.key});
  @override
  State<SimulatorPage> createState() => _SimulatorPageState();
}

class _SimulatorPageState extends State<SimulatorPage> {
  double amount = 500, reduction = 10;
  bool income = false;
  @override
  Widget build(BuildContext context) => LedgerView(
    builder: (context, ref, ledger) {
      final simulation = Simulator.run(
        ledger,
        DateTime.now(),
        amount.round() * 1000,
        income: income,
        reductionPercent: reduction.round(),
      );
      final scenarios = [
        ('Aujourd’hui', simulation.current, Palette.violet),
        ('Après le scénario', simulation.purchase, Palette.rose),
        ('Avec réduction', simulation.reduced, Palette.mint),
      ];
      final maximum = scenarios
          .map((s) => s.$2.abs())
          .fold(1, (a, b) => a > b ? a : b);
      return ContentPage(
        children: [
          const PageHeading(
            'Et si… vous voyiez la suite ?',
            'Explorez une décision avant de la prendre. Votre registre reste intact.',
          ),
          ResponsivePair(
            first: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.hub_outlined, color: Palette.violet),
                      SizedBox(width: 12),
                      Expanded(
                        child: Eyebrow(
                          'MoneyMind Future Simulator',
                          color: Palette.violet,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Votre prochain « et si »',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 20),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Un achat'),
                        icon: Icon(Icons.shopping_bag_outlined),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('Un revenu'),
                        icon: Icon(Icons.south_west_rounded),
                      ),
                    ],
                    selected: {income},
                    onSelectionChanged: (v) => setState(() => income = v.first),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    ledger.money(amount.round() * 1000),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      color: Palette.violet,
                    ),
                  ),
                  Slider(
                    value: amount,
                    min: 0,
                    max: 10000,
                    divisions: 200,
                    label: ledger.money(amount.round() * 1000),
                    onChanged: (v) => setState(() => amount = v),
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '0',
                        style: TextStyle(color: Palette.muted, fontSize: 10),
                      ),
                      Text(
                        '10 000',
                        style: TextStyle(color: Palette.muted, fontSize: 10),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Et si je réduisais mes dépenses restantes de ${reduction.round()} % ?',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Slider(
                    value: reduction,
                    min: 0,
                    max: 50,
                    divisions: 10,
                    onChanged: (v) => setState(() => reduction = v),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Le scénario « avec réduction » applique cette baisse aux dépenses restantes estimées du mois. Aucun revenu futur non enregistré n’est supposé.',
                    style: const TextStyle(
                      color: Palette.muted,
                      fontSize: 11,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),
            second: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle(
                    'Trois façons de voir demain',
                    subtitle: 'Comparaison des soldes après le scénario',
                  ),
                  for (final s in scenarios)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.$1,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Text(
                                ledger.money(s.$2),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: s.$3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TweenAnimationBuilder<double>(
                            duration: const Duration(milliseconds: 200),
                            tween: Tween(begin: 0, end: s.$2.abs() / maximum),
                            builder: (context, value, _) =>
                                LinearProgressIndicator(
                                  value: value,
                                  minHeight: 12,
                                  borderRadius: BorderRadius.circular(7),
                                  color: s.$3,
                                  backgroundColor: s.$3.withValues(alpha: .08),
                                ),
                          ),
                          if (s.$2 < 0)
                            const Text(
                              'Solde négatif',
                              style: TextStyle(
                                color: Palette.rose,
                                fontSize: 10,
                              ),
                            ),
                        ],
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Palette.violet.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          simulation.risk == 'Élevé'
                              ? Icons.warning_amber_rounded
                              : Icons.shield_outlined,
                          color: simulation.risk == 'Élevé'
                              ? Palette.rose
                              : Palette.mint,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Risque budgétaire : ${simulation.risk}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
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
                const SectionTitle('Ce que cela change concrètement'),
                _Result(
                  'Solde après le scénario',
                  ledger.money(simulation.purchase),
                ),
                _Result(
                  'Solde estimé en fin de mois',
                  simulation.monthEnd == null
                      ? 'Historique insuffisant'
                      : ledger.money(simulation.monthEnd!),
                ),
                _Result(
                  'Budgets cumulés restants',
                  simulation.remainingBudget == null
                      ? 'Aucun budget défini'
                      : ledger.money(simulation.remainingBudget!),
                ),
                _Result(
                  'Réservations d’objectifs à rééquilibrer',
                  ledger.money(simulation.goalShortfall),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Méthode : prévision sur les mois complets disponibles ; sinon, extrapolation des dépenses du mois après 7 jours calendaires. Les dépenses planifiées restantes sont déduites. Le risque compare le solde disponible après achat aux réservations et au solde initial (seuil de vigilance : 20 %).',
                  style: TextStyle(
                    color: Palette.muted,
                    fontSize: 11,
                    height: 1.7,
                  ),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (!income)
                      FilledButton.icon(
                        onPressed: amount <= 0
                            ? null
                            : () async {
                                final saved = await showEntryEditor(
                                  context,
                                  suggestedAmount: amount.round() * 1000,
                                  suggestedMerchant: 'Achat envisagé',
                                  planned: true,
                                );
                                if (saved && context.mounted) {
                                  toast(
                                    context,
                                    'Opération enregistrée selon le statut confirmé dans le formulaire.',
                                  );
                                }
                              },
                        icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                        label: const Text('Planifier cet achat'),
                      ),
                    OutlinedButton(
                      onPressed: () => context.go('/savings'),
                      child: const Text('Voir mes objectifs'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _Result extends StatelessWidget {
  const _Result(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 16,
      runSpacing: 8,
      children: [
        Text(label, style: const TextStyle(color: Palette.muted, fontSize: 12)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ],
    ),
  );
}
