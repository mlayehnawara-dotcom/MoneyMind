import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../data/models.dart';

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false, _initialized = false;
  static const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'moneymind_alerts',
      'Alertes financières',
      channelDescription: 'Budgets, épargne et opérations inhabituelles',
      importance: Importance.defaultImportance,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<bool> _initialize() async {
    if (!Platform.isAndroid && !Platform.isIOS) return false;
    if (!_initialized) {
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _initialized = true;
    }
    return true;
  }

  Future<bool> enable() async {
    if (!await _initialize()) return false;
    final allowed = Platform.isAndroid
        ? await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission()
        : await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true);
    _ready = allowed ?? false;
    return _ready;
  }

  Future<void> restore() async {
    if (!await _initialize()) return;
    _ready = Platform.isAndroid
        ? await _plugin
                  .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin
                  >()
                  ?.areNotificationsEnabled() ??
              false
        : (await _plugin
                      .resolvePlatformSpecificImplementation<
                        IOSFlutterLocalNotificationsPlugin
                      >()
                      ?.checkPermissions())
                  ?.isAlertEnabled ??
              false;
  }

  static int identifier(String value) {
    var hash = 2166136261;
    for (final code in value.codeUnits) {
      hash = ((hash ^ code) * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> publish(List<AlertEvent> alerts) async {
    if (!_ready) return;
    for (final alert in alerts) {
      await _plugin.show(
        identifier(alert.id),
        alert.title,
        alert.body,
        details,
      );
    }
  }

  Future<void> syncRecurring(Ledger ledger) async {
    if (!_ready) return;
    // Replace future schedules after edits/deletions; leave delivered alerts alone.
    for (final request in await _plugin.pendingNotificationRequests()) {
      if (request.payload == 'recurring') await _plugin.cancel(request.id);
    }
    final now = DateTime.now();
    final upcoming = [...ledger.recurring]
      ..sort((a, b) => a.nextDate.compareTo(b.nextDate));
    for (final payment in upcoming.take(50)) {
      final local = DateTime(
        payment.nextDate.year,
        payment.nextDate.month,
        payment.nextDate.day,
        9,
      );
      if (!local.isAfter(now)) continue;
      await _plugin.zonedSchedule(
        identifier('scheduled:${payment.id}'),
        'Paiement à venir',
        '${payment.name} : ${ledger.money(payment.amount)}. Confirmez le paiement dans MoneyMind.',
        tz.TZDateTime.from(local.toUtc(), tz.UTC),
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'recurring',
      );
    }
  }

  Future<void> disable() async {
    if (await _initialize()) await _plugin.cancelAll();
    _ready = false;
  }
}
