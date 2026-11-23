import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

/// Drift executor with explicit SQL migrations. No generated source is needed.
class MoneyDatabase extends GeneratedDatabase {
  MoneyDatabase(super.executor);
  factory MoneyDatabase.open() => MoneyDatabase(
    driftDatabase(
      name: 'moneymind',
      native: DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    ),
  );
  factory MoneyDatabase.memory() => MoneyDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      for (final statement in schemaStatements) {
        await customStatement(statement);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

const schemaStatements = [
  '''CREATE TABLE users (
    id TEXT PRIMARY KEY CHECK(id = 'local'), name TEXT NOT NULL,
    income INTEGER NOT NULL CHECK(income >= 0), currency TEXT NOT NULL CHECK(currency IN ('TND','EUR','USD'))
  )''',
  '''CREATE TABLE categories (
    id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE, icon TEXT NOT NULL, color INTEGER NOT NULL
  )''',
  '''CREATE TABLE transactions (
    id TEXT PRIMARY KEY, amount INTEGER NOT NULL CHECK(amount > 0 AND amount <= 1000000000000),
    kind TEXT NOT NULL CHECK(kind IN ('income','expense')),
    category_id TEXT NOT NULL REFERENCES categories(id), date TEXT NOT NULL,
    description TEXT NOT NULL CHECK(length(trim(description)) > 0), payment TEXT NOT NULL,
    merchant TEXT NOT NULL DEFAULT '', receipt TEXT,
    recurring INTEGER NOT NULL DEFAULT 0 CHECK(recurring IN (0,1)),
    planned INTEGER NOT NULL DEFAULT 0 CHECK(planned IN (0,1)), occurrence TEXT UNIQUE
  )''',
  'CREATE INDEX tx_date ON transactions(date)',
  'CREATE INDEX tx_category_date ON transactions(category_id,date)',
  '''CREATE TABLE budgets (
    id TEXT PRIMARY KEY, category_id TEXT NOT NULL REFERENCES categories(id), month TEXT NOT NULL,
    limit_amount INTEGER NOT NULL CHECK(limit_amount > 0),
    threshold INTEGER NOT NULL CHECK(threshold BETWEEN 1 AND 100), UNIQUE(category_id,month)
  )''',
  '''CREATE TABLE savings_goals (
    id TEXT PRIMARY KEY, name TEXT NOT NULL CHECK(length(trim(name)) > 0),
    target INTEGER NOT NULL CHECK(target > 0), date TEXT NOT NULL
  )''',
  '''CREATE TABLE savings_contributions (
    id TEXT PRIMARY KEY, goal_id TEXT NOT NULL REFERENCES savings_goals(id) ON DELETE CASCADE,
    amount INTEGER NOT NULL CHECK(amount != 0), date TEXT NOT NULL
  )''',
  '''CREATE TABLE recurring_transactions (
    id TEXT PRIMARY KEY, name TEXT NOT NULL, category_id TEXT NOT NULL REFERENCES categories(id),
    amount INTEGER NOT NULL CHECK(amount > 0), next_date TEXT NOT NULL, day INTEGER NOT NULL CHECK(day BETWEEN 1 AND 31)
  )''',
  '''CREATE TABLE anomaly_events (
    id TEXT PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL,
    type TEXT NOT NULL, date TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'new' CHECK(status IN ('new','dismissed','confirmed'))
  )''',
  '''CREATE TABLE financial_insights (
    id TEXT PRIMARY KEY, month TEXT NOT NULL, body TEXT NOT NULL, generated_at TEXT NOT NULL
  )''',
  'CREATE TABLE app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
];
