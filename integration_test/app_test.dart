import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:moneymind/app.dart';
import 'package:moneymind/core/providers.dart';
import 'package:moneymind/core/router/app_router.dart';
import 'package:moneymind/data/database/database.dart';
import 'package:moneymind/data/models.dart';
import 'package:moneymind/data/repositories/ledger_repository.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'isolated on-device SQLite, transaction editor, navigation and reopen',
    (tester) async {
      await initializeDateFormatting('fr');
      final directory = await Directory.systemTemp.createTemp(
        'moneymind-integration-',
      );
      final file = File('${directory.path}/test.sqlite');
      final db = MoneyDatabase(NativeDatabase(file));
      final repository = LedgerRepository(db);
      await repository.initialize();
      await repository.saveProfile(
        const Profile(name: 'Amira', onboarded: true),
      );
      appRouter.go('/transactions');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [repositoryProvider.overrideWithValue(repository)],
          child: const MoneyMindApp(
            skipSplash: true,
            skipSecurityBootstrap: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Montant (TND)'),
        '12.345',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Café intégration',
      );
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.text('Café intégration'), findsOneWidget);
      expect((await repository.load()).entries.single.amount, 12345);
      await tester.tap(find.text('Accueil').last);
      await tester.pumpAndSettle();
      expect(find.text('Bonjour, Amira.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await db.close();
      final reopened = MoneyDatabase(NativeDatabase(file));
      expect(
        (await LedgerRepository(reopened).load()).entries.single.description,
        'Café intégration',
      );
      await reopened.close();
      await directory.delete(recursive: true);
    },
  );
}
