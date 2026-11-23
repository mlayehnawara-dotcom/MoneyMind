import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moneymind/data/database/database.dart';
import 'package:moneymind/data/models.dart';
import 'package:moneymind/data/repositories/ledger_repository.dart';

void main() {
  test('export an explicitly marked optional demo dataset', () async {
    final db = MoneyDatabase.memory();
    try {
      final repository = LedgerRepository(db);
      await repository.initialize();
      await repository.createDemo(const Profile(name: 'Amira'), DateTime.now());
      await Directory('demo').create(recursive: true);
      await File('demo/moneymind-demo.json')
          .writeAsString(await repository.exportJson());
    } finally {
      await db.close();
    }
  });
}
