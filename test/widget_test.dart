import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:moneymind/app.dart';
import 'package:moneymind/core/providers.dart';
import 'package:moneymind/core/router/app_router.dart';
import 'package:moneymind/data/database/database.dart';
import 'package:moneymind/data/models.dart';
import 'package:moneymind/data/repositories/ledger_repository.dart';

class FixedLedgerController extends LedgerController {
  FixedLedgerController(this.value);
  final Ledger value;
  @override
  Future<Ledger> build() async => value;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr');
    final font = FontLoader('MoneyMindSans');
    for (final name in ['Regular', 'Medium', 'Bold', 'Black']) {
      font.addFont(rootBundle.load('assets/fonts/Roboto-$name.ttf'));
    }
    await font.load();
    final roboto = FontLoader('Roboto');
    for (final name in ['Regular', 'Medium', 'Bold', 'Black']) {
      roboto.addFont(rootBundle.load('assets/fonts/Roboto-$name.ttf'));
    }
    await roboto.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  Future<void> pumpApp(
    WidgetTester tester,
    Ledger ledger, {
    Size size = const Size(390, 844),
    String path = '/',
    LedgerRepository? repository,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    appRouter.go(path);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerProvider.overrideWith(() => FixedLedgerController(ledger)),
          if (repository != null)
            repositoryProvider.overrideWithValue(repository),
        ],
        child: const RepaintBoundary(
          key: ValueKey('capture'),
          child: MoneyMindApp(skipSplash: true, skipSecurityBootstrap: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'first launch explains the app and opens a validated profile form',
    (tester) async {
      await pumpApp(tester, const Ledger());
      expect(
        find.text('Votre argent.\nEnfin, une vue claire.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Passer l’introduction'));
      await tester.pumpAndSettle();
      expect(find.text('Bienvenue chez vous.'), findsOneWidget);
      await tester.ensureVisible(find.text('C’est parti'));
      await tester.tap(find.text('C’est parti'));
      await tester.pumpAndSettle();
      expect(find.text('Comment vous appelez-vous ?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'five destinations navigate and assistant answers actual empty data',
    (tester) async {
      await pumpApp(
        tester,
        const Ledger(profile: Profile(name: 'Amira', onboarded: true)),
      );
      expect(find.text('Bonjour, Amira.'), findsOneWidget);
      await tester.tap(find.text('Transactions').last);
      await tester.pumpAndSettle();
      expect(find.text('Votre argent en mouvement'), findsOneWidget);
      await tester.tap(find.text('Analyses').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Comprendre aujourd’hui. Anticiper demain.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Assistant').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.text('Combien ai-je dépensé cette semaine ?'),
      );
      await tester.tap(find.text('Combien ai-je dépensé cette semaine ?'));
      await tester.pumpAndSettle();
      expect(find.textContaining('0,000 DT depuis lundi'), findsOneWidget);
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      expect(find.text('Un espace à votre image'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 740),
    const Size(768, 1024),
    const Size(1440, 900),
  ]) {
    testWidgets('dashboard has no overflow at ${size.width.toInt()}px', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const Ledger(
          profile: Profile(name: 'Amira', onboarded: true, demo: true),
        ),
        size: size,
      );
      expect(find.textContaining('MODE DÉMONSTRATION'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'real demo ledger renders charts and simulator without changing transactions',
    (tester) async {
      final db = MoneyDatabase.memory();
      final repo = LedgerRepository(db);
      await repo.initialize();
      await repo.createDemo(const Profile(name: 'Amira'), DateTime.now());
      final ledger = await repo.load();
      await db.close();
      await pumpApp(tester, ledger, size: const Size(1440, 1000));
      expect(tester.takeException(), isNull);
      await capture(tester, 'dashboard-desktop');
      await tester.tap(find.text('Simulateur').first);
      await tester.pumpAndSettle();
      expect(find.text('Votre prochain « et si »'), findsOneWidget);
      final slider = find.byType(Slider).first;
      await tester.drag(slider, const Offset(90, 0));
      await tester.pumpAndSettle();
      expect(ledger.entries.length, greaterThan(90));
      expect(tester.takeException(), isNull);
      await capture(tester, 'simulator-desktop');
      appRouter.go('/analytics');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture(tester, 'analytics-desktop');
      tester.view.physicalSize = const Size(390, 844);
      appRouter.go('/');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture(tester, 'dashboard-mobile');
    },
  );
  testWidgets('secondary destinations fit a compact phone with real data', (
    tester,
  ) async {
    final db = MoneyDatabase.memory();
    final repo = LedgerRepository(db);
    await repo.initialize();
    await repo.createDemo(const Profile(name: 'Amira'), DateTime.now());
    final ledger = await repo.load();
    await db.close();
    await pumpApp(tester, ledger, size: const Size(320, 740));
    for (final path in [
      '/transactions',
      '/analytics',
      '/budgets',
      '/savings',
      '/recurring',
      '/alerts',
      '/simulator',
      '/scanner',
      '/profile',
    ]) {
      appRouter.go(path);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: path);
      final scroll = find.byType(SingleChildScrollView);
      if (scroll.evaluate().isNotEmpty) {
        await tester.drag(scroll.last, const Offset(0, -1400));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$path scrolled');
      }
    }
  });
  testWidgets(
    'transaction forms create, edit and delete a persisted operation',
    (tester) async {
      final db = MoneyDatabase.memory();
      final repo = LedgerRepository(db);
      addTearDown(db.close);
      await repo.initialize();
      await repo.saveProfile(const Profile(name: 'Amira', onboarded: true));
      await pumpApp(
        tester,
        await repo.load(),
        path: '/transactions',
        repository: repo,
      );
      Future<void> saveAndWait(String expected) async {
        await tester.runAsync(() async {
          await tester.tap(find.text('Enregistrer'));
          for (var i = 0; i < 100; i++) {
            final entries =
                ProviderScope.containerOf(
                  tester.element(find.byType(MoneyMindApp)),
                ).read(ledgerProvider).asData?.value.entries ??
                [];
            if (entries.length == 1 && entries.single.description == expected) {
              return;
            }
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          fail('Transaction was not saved');
        });
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Ajouter'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Montant (TND)'),
        '12.345',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Café test',
      );
      await saveAndWait('Café test');
      expect((await repo.load()).entries.single.amount, 12345);
      await tester.ensureVisible(find.text('Café test'));
      await tester.tap(find.text('Café test'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Montant (TND)'),
        '15.500',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Café corrigé',
      );
      await saveAndWait('Café corrigé');
      expect((await repo.load()).entries.single.amount, 15500);
      await tester.ensureVisible(find.text('Café corrigé'));
      await tester.tap(find.text('Café corrigé'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmer'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.runAsync(() async {
        for (var i = 0; i < 100; i++) {
          if (ProviderScope.containerOf(
                tester.element(find.byType(MoneyMindApp)),
              ).read(ledgerProvider).asData?.value.entries.isEmpty ??
              false) {
            return;
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        fail('Transaction was not deleted');
      });
      await tester.pumpAndSettle();
      expect((await repo.load()).entries, isEmpty);
      expect(find.text('Café corrigé'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

Future<void> capture(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_SCREENSHOTS')) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final directory = Directory('docs/screenshots');
    await directory.create(recursive: true);
    await File('${directory.path}/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
