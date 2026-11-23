import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymind/data/database/database.dart';
import 'package:moneymind/data/models.dart';
import 'package:moneymind/data/repositories/ledger_repository.dart';

import 'fixtures.dart';

void main() {
  late MoneyDatabase db;
  late LedgerRepository repo;
  var closed = false;
  setUp(() async {
    closed = false;
    db = MoneyDatabase.memory();
    repo = LedgerRepository(db);
    await repo.initialize();
  });
  tearDown(() async {
    if (!closed) await db.close();
  });

  test('schema, defaults and empty calculations', () async {
    final data = await repo.load();
    expect(data.categories, hasLength(10));
    expect(data.entries, isEmpty);
    expect(data.balance(testNow), 0);
    expect(data.sum(testNow, testNow), 0);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 1);
  });
  test(
    'transaction create, update and delete recompute money totals',
    () async {
      await repo.saveEntry(expense('salary', 1000000, kind: 'income'), testNow);
      await repo.saveEntry(expense('expense', 12550), testNow);
      expect((await repo.load()).balance(testNow), 987450);
      await repo.saveEntry(expense('expense', 50000), testNow);
      expect((await repo.load()).sum(testNow, testNow), 50000);
      expect(
        (await repo.load()).sum(testNow, testNow, expense: false),
        1000000,
      );
      await repo.deleteEntry('expense');
      expect((await repo.load()).balance(testNow), 1000000);
    },
  );
  test('negative, blank, future actual, unknown category and missing dates rejected', () async {
    await expectLater(
      repo.saveEntry(expense('bad', -1), testNow),
      throwsFormatException,
    );
    await expectLater(
      repo.saveEntry(expense('future', 1000, date: DateTime(2027)), testNow),
      throwsFormatException,
    );
    await expectLater(
      repo.saveEntry(expense('unknown', 1000, category: 'missing'), testNow),
      throwsA(anything),
    );
    await expectLater(
      db.customStatement(
        "INSERT INTO transactions (id,amount,kind,category_id,description,payment) VALUES ('x',10,'expense','food','Test','Carte')",
      ),
      throwsA(anything),
    );
    await expectLater(
      repo.saveEntry(
        Entry(
          id: 'blank',
          amount: 1,
          kind: 'expense',
          categoryId: 'food',
          date: testNow,
          description: ' ',
        ),
        testNow,
      ),
      throwsFormatException,
    );
    expect((await repo.load()).entries, isEmpty);
  });
  test('planned entries do not alter balance or monthly totals', () async {
    await repo.saveEntry(
      expense('plan', 500000, planned: true, date: DateTime(2027)),
      testNow,
    );
    expect((await repo.load()).balance(testNow), 0);
  });
  test(
    'budgets are unique by month/category and alerts deduplicate persistently',
    () async {
      await repo.saveBudget(const Budget('b', 'food', '2026-11', 100000));
      await repo.saveBudget(const Budget('b2', 'food', '2026-11', 100000));
      await repo.saveEntry(expense('e', 90000), testNow);
      expect((await repo.load()).budgets, hasLength(1));
      expect(await repo.refreshAlerts(testNow), hasLength(2));
      expect(await repo.refreshAlerts(testNow), isEmpty);
      final alert = (await repo.load()).alerts.first;
      await repo.setAlertStatus(alert.id, 'dismissed');
      await repo.refreshAlerts(testNow);
      expect(
        (await repo.load()).alerts.firstWhere((a) => a.id == alert.id).status,
        'dismissed',
      );
    },
  );
  test('saving reserves available balance, withdrawals persist and cascade releases funds', () async {
    await repo.saveEntry(expense('income', 1000000, kind: 'income'), testNow);
    await repo.saveGoal(SavingsGoal('g', 'Laptop', 2500000, DateTime(2027)));
    await repo.contribute('g', 400000, testNow);
    var ledger = await repo.load();
    expect(ledger.balance(testNow), 1000000);
    expect(ledger.available(testNow), 600000);
    expect(ledger.sum(testNow, testNow), 0);
    await expectLater(
      repo.contribute('g', 700000, testNow),
      throwsFormatException,
    );
    await expectLater(
      repo.contribute('g', -500000, testNow),
      throwsFormatException,
    );
    await repo.contribute('g', -100000, testNow);
    ledger = await repo.load();
    expect(ledger.saved('g'), 300000);
    expect(ledger.contributions, hasLength(2));
    await repo.deleteGoal('g');
    expect((await repo.load()).available(testNow), 1000000);
  });
  test(
    'recurring payments post once and preserve day through short months',
    () async {
      final january = DateTime(2026, 1, 31, 12);
      await repo.saveRecurring(
        RecurringPayment(
          'r',
          'Internet',
          'subscriptions',
          45000,
          DateTime(2026, 1, 31),
          31,
        ),
      );
      await repo.payRecurring('r', january);
      var ledger = await repo.load();
      expect(ledger.entries, hasLength(1));
      expect(ledger.recurring.single.nextDate, DateTime(2026, 2, 28));
      await expectLater(repo.payRecurring('r', january), throwsFormatException);
      await repo.payRecurring('r', DateTime(2026, 2, 28, 12));
      ledger = await repo.load();
      expect(ledger.recurring.single.nextDate, DateTime(2026, 3, 31));
    },
  );
  test('export/import roundtrip and malformed import rolls back', () async {
    await repo.saveProfile(const Profile(name: 'Amira', onboarded: true));
    await repo.saveEntry(expense('e', 12345), testNow);
    final backup = await repo.exportJson();
    await repo.saveEntry(expense('another', 50000), testNow);
    await repo.importJson(backup, testNow);
    expect((await repo.load()).entries, hasLength(1));
    final invalid = jsonDecode(backup) as Map<String, dynamic>;
    (invalid['transactions'] as List).add({
      ...((invalid['transactions'] as List).first as Map),
      'id': 'invalid',
      'category_id': 'missing',
    });
    await expectLater(
      repo.importJson(jsonEncode(invalid), testNow),
      throwsA(anything),
    );
    expect((await repo.load()).entries.single.amount, 12345);
  });
  test('EUR backups restore currency before monetary records', () async {
    await repo.saveProfile(
      const Profile(name: 'Amira', onboarded: true, currency: 'EUR'),
    );
    await repo.saveEntry(expense('e', 12340), testNow);
    final backup = await repo.exportJson();
    await repo.reset();
    await repo.importJson(backup, testNow);
    expect((await repo.load()).profile.currency, 'EUR');
    expect((await repo.load()).entries.single.amount, 12340);
  });
  test('EUR precision is enforced below the form layer', () async {
    await repo.saveProfile(
      const Profile(name: 'Amira', onboarded: true, currency: 'EUR'),
    );
    await expectLater(
      repo.saveEntry(expense('fraction', 12345), testNow),
      throwsFormatException,
    );
    await expectLater(
      repo.saveBudget(const Budget('b', 'food', '2026-11', 12345)),
      throwsFormatException,
    );
    expect((await repo.load()).entries, isEmpty);
    expect((await repo.load()).budgets, isEmpty);
  });
  test('currency cannot silently reinterpret an existing ledger', () async {
    await repo.saveEntry(expense('e', 1000), testNow);
    await expectLater(
      repo.saveProfile(const Profile(name: 'Amira', currency: 'EUR')),
      throwsFormatException,
    );
  });
  test('demo requires opt-in and is labeled, reset is clean', () async {
    expect((await repo.load()).profile.demo, isFalse);
    await repo.createDemo(const Profile(name: 'Amira'), testNow);
    final ledger = await repo.load();
    expect(ledger.profile.demo, isTrue);
    expect(ledger.entries.length, greaterThan(90));
    expect(ledger.available(testNow), greaterThanOrEqualTo(0));
    await expectLater(
      repo.createDemo(const Profile(name: 'Amira'), testNow),
      throwsFormatException,
    );
    await repo.reset();
    expect((await repo.load()).entries, isEmpty);
    expect((await repo.load()).profile.onboarded, isFalse);
  });
  test('file-backed SQLite survives close and reopen', () async {
    await db.close();
    closed = true;
    final directory = await Directory.systemTemp.createTemp('moneymind-test-');
    final file = File('${directory.path}/ledger.sqlite');
    final first = MoneyDatabase(NativeDatabase(file));
    final one = LedgerRepository(first);
    await one.initialize();
    await one.saveEntry(expense('persist', 12345), testNow);
    await first.close();
    final second = MoneyDatabase(NativeDatabase(file));
    try {
      expect(
        (await LedgerRepository(second).load()).entries.single.amount,
        12345,
      );
    } finally {
      await second.close();
      await directory.delete(recursive: true);
    }
  });
}
