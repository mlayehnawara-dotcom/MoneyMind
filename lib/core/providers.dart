import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/database.dart';
import '../data/models.dart';
import '../data/repositories/ledger_repository.dart';
import 'services/notification_service.dart';
import 'services/security_service.dart';

final databaseProvider = Provider<MoneyDatabase>((ref) {
  final db = MoneyDatabase.open();
  ref.onDispose(db.close);
  return db;
});
final repositoryProvider = Provider(
  (ref) => LedgerRepository(ref.watch(databaseProvider)),
);
final securityProvider = Provider((ref) => SecurityService());
final notificationProvider = Provider((ref) => NotificationService());
final ledgerProvider = AsyncNotifierProvider<LedgerController, Ledger>(
  LedgerController.new,
);

class LedgerController extends AsyncNotifier<Ledger> {
  @override
  Future<Ledger> build() async {
    final repository = ref.watch(repositoryProvider);
    await repository.initialize();
    final alerts = await repository.refreshAlerts(DateTime.now());
    final ledger = await repository.load();
    await _notifications(ledger, alerts);
    return ledger;
  }

  Future<void> reload() async {
    final repository = ref.read(repositoryProvider);
    final alerts = await repository.refreshAlerts(DateTime.now());
    final ledger = await repository.load();
    state = AsyncData(ledger);
    await _notifications(ledger, alerts);
  }

  Future<void> _notifications(Ledger ledger, List<AlertEvent> alerts) async {
    if (ledger.profile.notifications) {
      try {
        final service = ref.read(notificationProvider);
        await service.restore();
        await service.publish(alerts);
        await service.syncRecurring(ledger);
      } catch (_) {
        /* In-app alerts remain persisted. */
      }
    }
  }

  Future<void> mutate(
    Future<void> Function(LedgerRepository repository) action,
  ) async {
    await action(ref.read(repositoryProvider));
    await reload();
  }
}
