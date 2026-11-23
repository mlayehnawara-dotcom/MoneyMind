import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/transactions/entry_editor.dart';
import '../providers.dart';
import '../theme/app_theme.dart';
import 'components.dart';

const destinations = [
  ('/', 'Accueil', Icons.space_dashboard_outlined),
  ('/transactions', 'Transactions', Icons.swap_horiz_rounded),
  ('/analytics', 'Analyses', Icons.bar_chart_rounded),
  ('/coach', 'Assistant', Icons.auto_awesome_outlined),
  ('/profile', 'Profil', Icons.person_outline_rounded),
];

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = MediaQuery.sizeOf(context).width >= 1050;
    final ledger = ref.watch(ledgerProvider).asData?.value;
    final selected = destinations.indexWhere((d) => d.$1 == location);
    final main = Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 36 : 20,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).dividerColor.withValues(alpha: .7),
              ),
            ),
          ),
          child: Row(
            children: [
              if (!wide) ...[
                const BrandMark(size: 32),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  wide ? 'Votre espace personnel' : 'MoneyMind',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: wide ? 13 : 19,
                    fontWeight: wide ? FontWeight.w500 : FontWeight.w800,
                    color: wide
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : null,
                  ),
                ),
              ),
              if (wide) ...[
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 13,
                  color: Palette.muted,
                ),
                const SizedBox(width: 6),
                const Text(
                  'Local & privé',
                  style: TextStyle(fontSize: 11, color: Palette.muted),
                ),
                const SizedBox(width: 24),
              ],
              IconButton(
                tooltip: 'Alertes',
                onPressed: () => context.go('/alerts'),
                icon: Badge(
                  isLabelVisible:
                      ledger?.alerts.any((a) => a.status == 'new') ?? false,
                  smallSize: 7,
                  backgroundColor: Palette.violet,
                  child: const Icon(Icons.notifications_none_rounded, size: 22),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () => context.go('/profile'),
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: Palette.violet.withValues(alpha: .14),
                  child: Text(
                    ledger?.profile.name.characters.firstOrNull
                            ?.toUpperCase() ??
                        'M',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Palette.violet,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (ledger?.profile.demo ?? false)
          Container(
            width: double.infinity,
            color: Palette.purple.withValues(alpha: .12),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: const Text(
              'MODE DÉMONSTRATION · Données fictives pour explorer MoneyMind',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Palette.violet,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Expanded(child: child),
      ],
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (wide)
              SizedBox(
                width: 238,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      right: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                  child: ListView(
                    children: [
                      const Row(
                        children: [
                          BrandMark(size: 37),
                          SizedBox(width: 10),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'MoneyMind',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.only(top: 10, bottom: 40, left: 3),
                        child: Eyebrow(
                          'L’esprit libre, côté finances',
                          color: Palette.muted,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(left: 12, bottom: 12),
                        child: Eyebrow('Espace personnel'),
                      ),
                      for (final d in destinations)
                        _SideLink(d.$1, d.$2, d.$3, selected: location == d.$1),
                      const SizedBox(height: 30),
                      const Padding(
                        padding: EdgeInsets.only(left: 12, bottom: 12),
                        child: Eyebrow('Aller plus loin'),
                      ),
                      _SideLink(
                        '/simulator',
                        'Simulateur',
                        Icons.hub_outlined,
                        selected: location == '/simulator',
                      ),
                      _SideLink(
                        '/savings',
                        'Objectifs d’épargne',
                        Icons.flag_outlined,
                        selected: location == '/savings',
                      ),
                      _SideLink(
                        '/budgets',
                        'Mes budgets',
                        Icons.donut_small_rounded,
                        selected: location == '/budgets',
                      ),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            colors: [
                              Palette.purple.withValues(alpha: .2),
                              Palette.violet.withValues(alpha: .04),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(
                            color: Palette.violet.withValues(alpha: .15),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: Palette.violet,
                              size: 22,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Un peu plus clair.\nChaque jour.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                              ),
                              onPressed: () => context.go('/coach'),
                              child: const Text('Parler à mon coach  ›'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Center(
                        child: Text(
                          'MONEY MIND  /  V 1.0',
                          style: TextStyle(
                            fontSize: 9,
                            color: Palette.muted,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(child: main),
          ],
        ),
      ),
      floatingActionButton: !wide && location == '/transactions'
          ? FloatingActionButton(
              tooltip: 'Ajouter une opération',
              onPressed: () => showEntryEditor(context),
              backgroundColor: Palette.purple,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add_rounded),
            )
          : null,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: selected < 0 ? 0 : selected,
              onDestinationSelected: (i) => context.go(destinations[i].$1),
              destinations: destinations
                  .map(
                    (d) => NavigationDestination(icon: Icon(d.$3), label: d.$2),
                  )
                  .toList(),
            ),
    );
  }
}

class _SideLink extends StatelessWidget {
  const _SideLink(this.path, this.label, this.icon, {required this.selected});
  final String path, label;
  final IconData icon;
  final bool selected;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Material(
      color: selected
          ? Palette.purple.withValues(alpha: .15)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => context.go(path),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? Palette.violet : Palette.muted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? Palette.violet
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: Palette.violet,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
