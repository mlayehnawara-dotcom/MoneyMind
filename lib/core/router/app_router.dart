import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/dashboard/dashboard_page.dart';
import '../../features/transactions/transactions_page.dart';
import '../../features/analytics/analytics_page.dart';
import '../../features/financial_coach/coach_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/budgets/budgets_page.dart';
import '../../features/savings/savings_page.dart';
import '../../features/future_simulator/simulator_page.dart';
import '../../features/receipt_scanner/scanner_page.dart';
import '../../features/alerts/alerts_page.dart';
import '../../features/recurring/recurring_page.dart';
import '../widgets/app_shell.dart';

final appRouter = GoRouter(
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          AppShell(location: state.uri.path, child: child),
      routes: [
        route('/', const DashboardPage()),
        route('/transactions', const TransactionsPage()),
        route('/analytics', const AnalyticsPage()),
        route('/coach', const CoachPage()),
        route('/profile', const SettingsPage()),
        route('/budgets', const BudgetsPage()),
        route('/savings', const SavingsPage()),
        route('/simulator', const SimulatorPage()),
        route('/scanner', const ScannerPage()),
        route('/alerts', const AlertsPage()),
        route('/recurring', const RecurringPage()),
      ],
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    body: Center(
      child: FilledButton(
        onPressed: () => context.go('/'),
        child: const Text('Revenir à l’accueil'),
      ),
    ),
  ),
);

GoRoute route(String path, Widget child) => GoRoute(
  path: path,
  pageBuilder: (context, state) => CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
    transitionDuration: const Duration(milliseconds: 180),
  ),
);
