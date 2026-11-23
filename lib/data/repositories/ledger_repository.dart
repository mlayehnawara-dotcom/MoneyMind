import 'dart:convert';
import 'dart:math' as math;

import 'package:uuid/uuid.dart';

import '../../core/money.dart';
import '../../intelligence/recommendations/insights.dart';
import '../database/database.dart';
import '../models.dart';

class LedgerRepository {
  LedgerRepository(this.db);
  final MoneyDatabase db;
  static const uuid = Uuid();

  Future<void> _validateAmount(int amount, {bool signed = false}) async {
    if ((!signed && amount <= 0) ||
        amount == 0 ||
        amount.abs() > 1000000000000) {
      throw const FormatException('Montant hors des limites autorisées.');
    }
    final user = await db
        .customSelect("SELECT currency FROM users WHERE id='local'")
        .getSingleOrNull();
    if (user != null &&
        user.read<String>('currency') != 'TND' &&
        amount % 10 != 0) {
      throw const FormatException(
        'Cette devise accepte deux décimales uniquement.',
      );
    }
  }

  Future<void> initialize() async {
    await db.transaction(() async {
      for (final c in defaultCategories) {
        await put('categories', c.toJson(), ignore: true);
      }
    });
  }

  Future<List<Map<String, dynamic>>> rows(String table) async =>
      (await db.customSelect('SELECT * FROM $table').get())
          .map((r) => r.data)
          .toList();

  /// Internal table names and column names only; all data is bound, never interpolated.
  Future<void> put(
    String table,
    Map<String, Object?> data, {
    bool ignore = false,
  }) async {
    final keys = data.keys.join(',');
    final placeholders = List.filled(data.length, '?').join(',');
    final updates = data.keys
        .where((k) => k != 'id' && k != 'key')
        .map((k) => '$k=excluded.$k')
        .join(',');
    await db.customStatement(
      'INSERT ${ignore ? 'OR IGNORE ' : ''}INTO $table ($keys) VALUES ($placeholders)'
      '${ignore ? '' : ' ON CONFLICT DO UPDATE SET $updates'}',
      data.values.toList(),
    );
  }

  Future<Ledger> load() async {
    final settings = await rows('app_settings');
    final saved = settings.where((s) => s['key'] == 'profile').firstOrNull;
    return Ledger(
      profile: saved == null
          ? const Profile()
          : Profile.fromJson(
              jsonDecode(saved['value'] as String) as Map<String, dynamic>,
            ),
      categories: (await rows('categories')).map(Category.fromJson).toList(),
      entries: (await rows('transactions')).map(Entry.fromJson).toList()
        ..sort((a, b) => b.date.compareTo(a.date)),
      budgets: (await rows('budgets')).map(Budget.fromJson).toList(),
      goals: (await rows('savings_goals')).map(SavingsGoal.fromJson).toList(),
      contributions: (await rows('savings_contributions'))
          .map(Contribution.fromJson)
          .toList(),
      recurring:
          (await rows('recurring_transactions'))
              .map(RecurringPayment.fromJson)
              .toList()
            ..sort((a, b) => a.nextDate.compareTo(b.nextDate)),
      alerts: (await rows('anomaly_events')).map(AlertEvent.fromJson).toList()
        ..sort((a, b) => b.date.compareTo(a.date)),
    );
  }

  Future<void> saveProfile(Profile profile) async {
    if (profile.name.trim().isEmpty ||
        profile.income < 0 ||
        profile.income > 1000000000000 ||
        (profile.currency != 'TND' && profile.income % 10 != 0) ||
        !['TND', 'EUR', 'USD'].contains(profile.currency) ||
        !['dark', 'light', 'system'].contains(profile.theme)) {
      throw const FormatException('Profil invalide.');
    }
    final current = await load();
    if (profile.currency != current.profile.currency &&
        (current.entries.isNotEmpty ||
            current.goals.isNotEmpty ||
            current.budgets.isNotEmpty ||
            current.recurring.isNotEmpty)) {
      throw const FormatException(
        'La devise ne peut changer qu’avec un registre vide. Exportez puis réinitialisez vos données. Aucune conversion automatique.',
      );
    }
    await db.transaction(() async {
      await put('users', {
        'id': 'local',
        'name': profile.name.trim(),
        'income': profile.income,
        'currency': profile.currency,
      });
      await put('app_settings', {
        'key': 'profile',
        'value': jsonEncode(profile.toJson()),
      });
    });
  }

  Future<void> saveEntry(Entry entry, DateTime now) async {
    await _validateAmount(entry.amount);
    if (entry.amount <= 0 ||
        entry.amount > 1000000000000 ||
        entry.description.trim().isEmpty ||
        !['income', 'expense'].contains(entry.kind) ||
        (!entry.planned && entry.date.isAfter(now))) {
      throw const FormatException(
        'Montant, description ou date invalide. Utilisez une opération planifiée pour une date future.',
      );
    }
    await put('transactions', entry.toJson());
  }

  Future<void> deleteEntry(String id) =>
      db.customStatement('DELETE FROM transactions WHERE id=?', [id]);

  Future<void> saveBudget(Budget b) async {
    await _validateAmount(b.limit);
    if (b.limit <= 0 ||
        b.threshold < 1 ||
        b.threshold > 100 ||
        !RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(b.month)) {
      throw const FormatException('Budget invalide.');
    }
    await put('budgets', b.toJson());
  }

  Future<void> deleteBudget(String id) =>
      db.customStatement('DELETE FROM budgets WHERE id=?', [id]);
  Future<void> saveCategory(Category category) async {
    if (category.name.trim().isEmpty) {
      throw const FormatException('Donnez un nom à cette catégorie.');
    }
    await put('categories', category.toJson());
  }

  Future<void> saveGoal(SavingsGoal goal) async {
    await _validateAmount(goal.target);
    if (goal.name.trim().isEmpty || goal.target <= 0) {
      throw const FormatException('Objectif invalide.');
    }
    await put('savings_goals', goal.toJson());
  }

  Future<void> deleteGoal(String id) =>
      db.customStatement('DELETE FROM savings_goals WHERE id=?', [id]);
  Future<void> contribute(String goalId, int amount, DateTime now) async {
    await _validateAmount(amount, signed: true);
    await db.transaction(() async {
      final ledger = await load();
      if (!ledger.goals.any((g) => g.id == goalId) ||
          amount == 0 ||
          (amount > 0 && amount > ledger.available(now)) ||
          ledger.saved(goalId) + amount < 0) {
        throw const FormatException(
          'Montant indisponible. Un retrait ne peut dépasser l’épargne réservée.',
        );
      }
      await put(
        'savings_contributions',
        Contribution(uuid.v4(), goalId, amount, now).toJson(),
      );
    });
  }

  Future<void> saveRecurring(RecurringPayment payment) async {
    await _validateAmount(payment.amount);
    if (payment.amount <= 0 ||
        payment.name.trim().isEmpty ||
        payment.day < 1 ||
        payment.day > 31) {
      throw const FormatException('Paiement récurrent invalide.');
    }
    await put('recurring_transactions', payment.toJson());
  }

  Future<void> deleteRecurring(String id) =>
      db.customStatement('DELETE FROM recurring_transactions WHERE id=?', [id]);
  Future<void> payRecurring(String id, DateTime now) async {
    await db.transaction(() async {
      final ledger = await load();
      final payment = ledger.recurring.firstWhere((p) => p.id == id);
      if (payment.nextDate.isAfter(now)) {
        throw const FormatException(
          'Ce paiement n’est pas encore arrivé à échéance.',
        );
      }
      final nextMonth = monthShift(payment.nextDate, 1);
      final next = DateTime(
        nextMonth.year,
        nextMonth.month,
        math.min(
          payment.day,
          DateTime(nextMonth.year, nextMonth.month + 1, 0).day,
        ),
      );
      await saveEntry(
        Entry(
          id: uuid.v4(),
          amount: payment.amount,
          kind: 'expense',
          categoryId: payment.categoryId,
          date: payment.nextDate,
          description: payment.name,
          recurring: true,
          occurrence: '${payment.id}:${monthKey(payment.nextDate)}',
        ),
        now,
      );
      await saveRecurring(
        RecurringPayment(
          payment.id,
          payment.name,
          payment.categoryId,
          payment.amount,
          next,
          payment.day,
        ),
      );
    });
  }

  Future<List<AlertEvent>> refreshAlerts(DateTime now) async {
    final ledger = await load();
    final existing = ledger.alerts.map((a) => a.id).toSet();
    final candidates = Insights.alerts(ledger, now);
    final fresh = candidates.where((a) => !existing.contains(a.id)).toList();
    await db.transaction(() async {
      for (final alert in fresh) {
        await put('anomaly_events', alert.toJson(), ignore: true);
      }
      // Reconcile alerts invalidated by editing/deleting transactions or budgets.
      final valid = candidates.map((a) => a.id).toSet();
      for (final alert in ledger.alerts.where(
        (a) => a.status == 'new' && !valid.contains(a.id),
      )) {
        await setAlertStatus(alert.id, 'dismissed');
      }
      final texts = Insights.generate(ledger, now);
      await db.customStatement('DELETE FROM financial_insights WHERE month=?', [
        monthKey(now),
      ]);
      for (var i = 0; i < texts.length; i++) {
        await put('financial_insights', {
          'id': '${monthKey(now)}:$i',
          'month': monthKey(now),
          'body': texts[i],
          'generated_at': now.toIso8601String(),
        });
      }
    });
    return fresh;
  }

  Future<void> setAlertStatus(String id, String status) async {
    if (!['dismissed', 'confirmed'].contains(status)) {
      throw const FormatException('Statut invalide.');
    }
    await db.customStatement('UPDATE anomaly_events SET status=? WHERE id=?', [
      status,
      id,
    ]);
  }

  Future<String> exportJson() async {
    final data = <String, Object?>{
      'version': 1,
      'unit': 'currency/1000',
      'exported_at': DateTime.now().toIso8601String(),
    };
    for (final table in backupTables) {
      data[table] = await rows(table);
    }
    // PIN, biometrics, and receipt image bytes are deliberately excluded.
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<void> importJson(String text, DateTime now) async {
    if (text.length > 10000000) {
      throw const FormatException('Fichier trop volumineux (10 Mo maximum).');
    }
    final data = jsonDecode(text) as Map<String, dynamic>;
    if (data['version'] != 1 || data['unit'] != 'currency/1000') {
      throw const FormatException('Format de sauvegarde incompatible.');
    }
    for (final table in backupTables) {
      if (data[table] is! List || (data[table] as List).length > 50000) {
        throw const FormatException('Sauvegarde invalide.');
      }
      final keys = (data[table] as List)
          .map((row) => (row as Map)[table == 'app_settings' ? 'key' : 'id'])
          .toList();
      if (keys.any((id) => id is! String || id.trim().isEmpty) ||
          keys.toSet().length != keys.length) {
        throw const FormatException(
          'Identifiants manquants ou dupliqués dans la sauvegarde.',
        );
      }
    }
    final profileRow = (data['app_settings'] as List)
        .cast<Map<String, dynamic>>()
        .where((r) => r['key'] == 'profile')
        .firstOrNull;
    if (profileRow == null) throw const FormatException('Profil manquant.');
    final importedProfile = Profile.fromJson(
      jsonDecode(profileRow['value'] as String) as Map<String, dynamic>,
    );
    if (!importedProfile.onboarded || importedProfile.name.trim().isEmpty) {
      throw const FormatException('Profil invalide.');
    }
    // Decode every model before touching the database.
    final categories = (data['categories'] as List)
        .map((j) => Category.fromJson(j as Map<String, dynamic>))
        .toList();
    final entries = (data['transactions'] as List)
        .map((j) => Entry.fromJson(j as Map<String, dynamic>))
        .toList();
    final goals = (data['savings_goals'] as List)
        .map((j) => SavingsGoal.fromJson(j as Map<String, dynamic>))
        .toList();
    final contributions = (data['savings_contributions'] as List)
        .map((j) => Contribution.fromJson(j as Map<String, dynamic>))
        .toList();
    if (categories.isEmpty ||
        goals.any((g) => g.target <= 0 || g.name.trim().isEmpty)) {
      throw const FormatException('Données invalides.');
    }
    final totals = <String, int>{};
    final sortedContributions = [...contributions]
      ..sort((a, b) => a.date.compareTo(b.date));
    for (final c in sortedContributions) {
      if (!goals.any((g) => g.id == c.goalId) || c.date.isAfter(now)) {
        throw const FormatException('Contribution invalide.');
      }
      totals[c.goalId] = (totals[c.goalId] ?? 0) + c.amount;
      if (totals[c.goalId]! < 0 || c.amount == 0) {
        throw const FormatException('Historique de réservations invalide.');
      }
    }
    if (totals.values.any((v) => v < 0)) {
      throw const FormatException('Épargne négative dans la sauvegarde.');
    }
    await db.transaction(() async {
      await _clear();
      // Restore the currency before inserting records to avoid reinterpreting money.
      await saveProfile(
        importedProfile.copyWith(biometrics: false, notifications: false),
      );
      for (final c in categories) {
        await saveCategory(c);
      }
      // Strip external receipt paths; restored images must be attached again.
      for (final entry in entries) {
        await saveEntry(
          Entry.fromJson({...entry.toJson(), 'receipt': null}),
          now,
        );
      }
      for (final j in data['budgets'] as List) {
        await saveBudget(Budget.fromJson(j as Map<String, dynamic>));
      }
      for (final g in goals) {
        await saveGoal(g);
      }
      for (final c in contributions) {
        await _validateAmount(c.amount, signed: true);
        await put('savings_contributions', c.toJson());
      }
      for (final j in data['recurring_transactions'] as List) {
        await saveRecurring(
          RecurringPayment.fromJson(j as Map<String, dynamic>),
        );
      }
      for (final j in data['anomaly_events'] as List) {
        await put(
          'anomaly_events',
          AlertEvent.fromJson(j as Map<String, dynamic>).toJson(),
        );
      }
    });
  }

  Future<void> _clear() async {
    for (final table in backupTables.reversed) {
      await db.customStatement('DELETE FROM $table');
    }
  }

  Future<void> reset() => db.transaction(() async {
    await _clear();
    await initialize();
  });

  Future<void> createDemo(Profile profile, DateTime now) async {
    final existing = await load();
    if (existing.entries.isNotEmpty ||
        existing.budgets.isNotEmpty ||
        existing.goals.isNotEmpty ||
        existing.recurring.isNotEmpty) {
      throw const FormatException('Le mode démo nécessite un registre vide.');
    }
    await db.transaction(() async {
      await saveProfile(profile.copyWith(demo: true, onboarded: true));
      for (var offset = -6; offset <= 0; offset++) {
        final month = monthShift(now, offset);
        await saveEntry(
          Entry(
            id: uuid.v4(),
            amount: 2400000,
            kind: 'income',
            categoryId: 'other',
            date: DateTime(month.year, month.month, 1),
            description: 'Salaire · démonstration',
            merchant: 'Studio Atlas',
          ),
          now,
        );
        for (var day = 2; day <= 28; day += 2) {
          final date = DateTime(month.year, month.month, day, 10);
          if (date.isAfter(now)) continue;
          final category =
              defaultCategories[(day ~/ 2 + offset.abs()) %
                  defaultCategories.length];
          final amount = category.id == 'home'
              ? 550000
              : (18000 + (day * 731 + offset.abs() * 917) % 65000);
          await saveEntry(
            Entry(
              id: uuid.v4(),
              amount: amount,
              kind: 'expense',
              categoryId: category.id,
              date: date,
              description: '${category.name} · démonstration',
              merchant: category.id == 'food' ? 'Marché central' : '',
              recurring:
                  category.id == 'home' || category.id == 'subscriptions',
            ),
            now,
          );
        }
      }
      for (final pair in [
        ('food', 350000),
        ('transport', 150000),
        ('shopping', 200000),
        ('home', 600000),
      ]) {
        await saveBudget(Budget(uuid.v4(), pair.$1, monthKey(now), pair.$2));
      }
      final goal = SavingsGoal(
        uuid.v4(),
        'Mon prochain ordinateur',
        2500000,
        monthShift(now, 8),
      );
      await saveGoal(goal);
      await contribute(goal.id, 950000, now);
      await saveRecurring(
        RecurringPayment(
          uuid.v4(),
          'Internet maison',
          'subscriptions',
          45000,
          DateTime(now.year, now.month + 1, 5),
          5,
        ),
      );
    });
  }
}

const backupTables = [
  'categories',
  'transactions',
  'budgets',
  'savings_goals',
  'savings_contributions',
  'recurring_transactions',
  'anomaly_events',
  'financial_insights',
  'users',
  'app_settings',
];
