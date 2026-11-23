import 'package:flutter_test/flutter_test.dart';
import 'package:moneymind/data/models.dart';
import 'package:moneymind/intelligence/forecasting/forecaster.dart';
import 'package:moneymind/intelligence/scoring/health_score.dart';
import 'package:moneymind/intelligence/anomaly_rules/anomalies.dart';
import 'package:moneymind/intelligence/recommendations/insights.dart';
import 'package:moneymind/intelligence/simulation.dart';
import 'package:moneymind/features/financial_coach/coach_engine.dart';
import 'package:moneymind/features/receipt_scanner/receipt_parser.dart';

import 'fixtures.dart';

void main() {
  group('Forecast', () {
    test('known weighted average (100 + 400 + 900) / 6', () {
      final f = Forecaster.predict(
        historical([100000, 200000, 300000]),
        testNow,
      );
      expect(f.estimate, 233333);
      expect(f.mae, isNull);
    });
    test('empty or two months never fabricates a forecast', () {
      expect(Forecaster.predict(const Ledger(), testNow).estimate, isNull);
      expect(
        Forecaster.predict(historical([1000, 2000]), testNow).estimate,
        isNull,
      );
    });
    test('ignores active, future and planned amounts', () {
      final ledger = historical(
        [100000, 200000, 300000],
        extra: [
          expense('today', 999999),
          expense('future', 999999, date: DateTime(2027)),
          expense(
            'planned',
            999999,
            date: DateTime(2026, 10, 2),
            planned: true,
          ),
        ],
      );
      expect(Forecaster.predict(ledger, testNow).estimate, 233333);
    });
    test('includes zero months inside observed history', () {
      final ledger = Ledger(
        entries: [
          expense('a', 100000, date: DateTime(2026, 8, 1)),
          expense('b', 300000, date: DateTime(2026, 10, 1)),
        ],
      );
      expect(Forecaster.predict(ledger, testNow).values, [100000, 0, 300000]);
      expect(Forecaster.predict(ledger, testNow).estimate, 166667);
    });
    test('six months provides descriptive absolute variation', () {
      final f = Forecaster.predict(
        historical([100000, 100000, 100000, 100000, 100000, 100000]),
        testNow,
      );
      expect(f.estimate, 100000);
      expect(f.mae, 0);
    });
    test('category with insufficient history stays unknown', () {
      expect(
        Forecaster.predict(
          historical([100, 200, 300]),
          testNow,
          category: 'health',
        ).estimate,
        isNull,
      );
    });
  });
  group('Health score', () {
    test('empty data returns no score', () {
      expect(HealthScore.calculate(const Ledger(), testNow).score, isNull);
    });
    test('documented weights produce a known value', () {
      final ledger = Ledger(
        entries: [
          ...historical([100000, 100000, 100000]).entries,
          expense('income', 1000000, kind: 'income'),
          expense('spent', 100000, recurring: true),
        ],
        budgets: const [Budget('b', 'food', '2026-11', 50000)],
      );
      // Savings 100, adherence 0, stability 100, coverage 100, recurring 90.
      expect(HealthScore.calculate(ledger, testNow).score, 74);
    });
    test('missing factors are renormalized and all scores bounded', () {
      final ledger = Ledger(
        entries: [expense('salary', 1000000, kind: 'income')],
      );
      expect(HealthScore.calculate(ledger, testNow).score, 100);
      final overspent = Ledger(
        entries: [
          expense('salary', 10000, kind: 'income'),
          expense('e', 500000),
        ],
      );
      expect(
        HealthScore.calculate(overspent, testNow).score,
        inInclusiveRange(0, 100),
      );
    });
    test(
      'future savings contributions do not change past available balance',
      () {
        final ledger = Ledger(
          entries: [
            expense(
              'income',
              1000000,
              kind: 'income',
              date: DateTime(2026, 10, 1),
            ),
          ],
          contributions: [Contribution('c', 'g', 900000, testNow)],
        );
        expect(ledger.available(DateTime(2026, 10, 31)), 1000000);
        expect(ledger.available(testNow), 100000);
      },
    );
  });
  group('Anomalies', () {
    test(
      'daily frequency and total use earlier days, excluding planned entries',
      () {
        final history = [
          for (var day = 1; day <= 21; day++)
            expense('day$day', 10000, date: DateTime(2026, 11, day, 9)),
        ];
        final today = [
          for (var hour = 1; hour <= 7; hour++)
            expense('today$hour', 10000, date: DateTime(2026, 11, 23, hour)),
        ];
        final alerts = AnomalyDetector.detect(
          Ledger(entries: [...history, ...today]),
          testNow,
        );
        expect(
          alerts.where((a) => a.id.startsWith('anomaly:frequency:')),
          hasLength(1),
        );
        expect(
          alerts.where((a) => a.id.startsWith('anomaly:day:')),
          hasLength(1),
        );
        final planned = AnomalyDetector.detect(
          Ledger(
            entries: [
              ...history,
              for (var i = 0; i < 8; i++)
                expense('planned$i', 100000, planned: true),
            ],
          ),
          testNow,
        );
        expect(
          planned.where(
            (a) =>
                a.id.startsWith('anomaly:frequency:') ||
                a.id.startsWith('anomaly:day:'),
          ),
          isEmpty,
        );
      },
    );
    test('daily rules require fourteen calendar days of history', () {
      final alerts = AnomalyDetector.detect(
        Ledger(
          entries: [
            expense('yesterday', 10000, date: DateTime(2026, 11, 22)),
            for (var hour = 1; hour <= 8; hour++)
              expense('today$hour', 10000, date: DateTime(2026, 11, 23, hour)),
          ],
        ),
        testNow,
      );
      expect(
        alerts.where(
          (a) =>
              a.id.startsWith('anomaly:frequency:') ||
              a.id.startsWith('anomaly:day:'),
        ),
        isEmpty,
      );
    });
    test('constant baseline with zero MAD catches a high amount', () {
      final entries = [
        for (var i = 1; i <= 5; i++)
          expense('normal$i', 10000, date: DateTime(2026, 11, i)),
        expense('unusual', 100000),
      ];
      final alerts = AnomalyDetector.detect(Ledger(entries: entries), testNow);
      expect(
        alerts.where((a) => a.id.contains('amount:unusual')),
        hasLength(1),
      );
      expect(alerts.first.body, contains('5 achats antérieurs'));
    });
    test('small history does not claim an amount anomaly', () {
      expect(
        AnomalyDetector.detect(
          Ledger(entries: [expense('e', 1000000)]),
          testNow,
        ),
        isEmpty,
      );
    });
    test('identical nearby transactions require review', () {
      final ledger = Ledger(
        entries: [
          expense(
            'a',
            15000,
            date: testNow.subtract(const Duration(minutes: 5)),
          ),
          expense('b', 15000),
        ],
      );
      expect(
        AnomalyDetector.detect(
          ledger,
          testNow,
        ).any((a) => a.id.contains('duplicate:b')),
        isTrue,
      );
    });
  });
  group('Budgets and insights', () {
    test('thresholds fire at 70, 90 and 100 percent', () {
      for (final pair in [(69000, 0), (70000, 1), (90000, 2), (100000, 3)]) {
        final ledger = Ledger(
          entries: [expense('e', pair.$1)],
          budgets: const [Budget('b', 'food', '2026-11', 100000)],
        );
        expect(
          Insights.alerts(ledger, testNow).where((a) => a.type == 'budget'),
          hasLength(pair.$2),
        );
      }
    });
    test('compares like elapsed periods, not full vs partial months', () {
      final ledger = Ledger(
        entries: [
          expense('current', 20000),
          expense('previous', 10000, date: DateTime(2026, 10, 10)),
          expense('later', 50000, date: DateTime(2026, 10, 28)),
        ],
      );
      expect(Insights.generate(ledger, testNow).first, contains('100 %'));
    });
  });
  group('Simulator and savings', () {
    test('scenario is pure and reserves stay separate from expenses', () {
      final ledger = historical(
        [100000, 100000, 100000],
        extra: [expense('income', 1000000, kind: 'income')],
      );
      final before = ledger.entries.length;
      final result = Simulator.run(ledger, testNow, 800000);
      expect(result.current, 700000);
      expect(result.purchase, -100000);
      expect(result.monthEnd, -200000);
      expect(result.risk, 'Élevé');
      expect(ledger.entries.length, before);
    });
    test('cannot invent a month-end forecast without history', () {
      expect(Simulator.run(const Ledger(), testNow, 100000).monthEnd, isNull);
      expect(
        () => Simulator.run(const Ledger(), testNow, -1),
        throwsArgumentError,
      );
    });
    test(
      'goal suggestion rounds up and handles expired or completed targets',
      () {
        final goal = SavingsGoal('g', 'Laptop', 1000000, DateTime(2027, 2));
        expect(goal.monthlySuggested(0, testNow), 333334);
        expect(goal.monthlySuggested(1000000, testNow), 0);
        expect(
          SavingsGoal(
            'g',
            'Past',
            100000,
            DateTime(2026, 1),
          ).monthlySuggested(0, testNow),
          100000,
        );
      },
    );
  });
  group('Offline coach and OCR parser', () {
    test('weekly total uses actual transactions since Monday', () {
      final ledger = Ledger(
        entries: [
          expense('a', 10000),
          expense('past', 99999, date: DateTime(2026, 11, 22)),
          expense('planned', 99999, planned: true),
        ],
      );
      expect(
        CoachEngine.answer(
          'Combien ai-je dépensé cette semaine ?',
          ledger,
          testNow,
        ).text,
        contains('10,000 DT'),
      );
    });
    test('purchase intent parses thousands separated by spaces', () {
      final answer = CoachEngine.answer(
        'Puis-je acheter un ordinateur à 2 000 DT ?',
        const Ledger(),
        testNow,
      );
      expect(answer.text, contains('2 000,000 DT'));
      expect(answer.path, '/simulator');
    });
    test('unknown intent discloses rules, no LLM', () {
      expect(
        CoachEngine.answer('Bonjour', const Ledger(), testNow).text,
        contains('sans modèle de langage'),
      );
    });
    test('receipt prefers total and leaves ambiguous totals missing', () {
      final draft = ReceiptParser.parse(
        'CARREFOUR\nArticle 5.000\nSous-total 5.000\nTOTAL TTC 6,500 DT',
      );
      expect(draft.amount, 6500);
      expect(draft.merchant, 'CARREFOUR');
      expect(draft.categoryId, 'food');
      expect(ReceiptParser.parse('PHARMACIE\nArticle 12,000').amount, isNull);
      expect(
        ReceiptParser.parse('PHARMACIE\nArticle 12,000').categoryId,
        'health',
      );
    });
  });
}
