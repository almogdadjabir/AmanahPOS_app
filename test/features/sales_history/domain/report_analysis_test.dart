import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/report_range_math.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../report_fixtures.dart';

void main() {
  group('deltaPercent', () {
    test('up, down and flat', () {
      expect(deltaPercent(114, 100), closeTo(14, 1e-9));
      expect(deltaPercent(94, 100), closeTo(-6, 1e-9));
      expect(deltaPercent(100, 100), 0);
    });
    test(
      'a percentage that would mislead is withheld; the money change stays',
      () {
        // Negative result, negative or zero base, absurd jump: no percent.
        expect(deltaPercent(-2900.82, 100), isNull);
        expect(deltaPercent(100, -500), isNull);
        expect(deltaPercent(28018, 100), isNull);
        expect(absoluteChange(-2900.82, 100), closeTo(-3000.82, 1e-9));
        expect(absoluteChange(100, 100), isNull);
        expect(absoluteChange(5, null), isNull);
      },
    );
    test('no previous or a zero previous gives nothing to compare', () {
      expect(deltaPercent(50, null), isNull);
      expect(deltaPercent(50, 0), isNull);
    });
  });

  group('previousRange', () {
    DateTime d(int y, int m, int day) => DateTime(y, m, day);

    test('today is yesterday', () {
      final r = previousRange(
        ReportPreset.today,
        d(2026, 11, 29),
        d(2026, 11, 29),
      );
      expect(r.from, d(2026, 11, 28));
      expect(r.to, d(2026, 11, 28));
    });

    test('this week is the same weekdays of last week', () {
      // Monday 23 to Thursday 26.
      final r = previousRange(
        ReportPreset.thisWeek,
        d(2026, 11, 23),
        d(2026, 11, 26),
      );
      expect(r.from, d(2026, 11, 16));
      expect(r.to, d(2026, 11, 19));
    });

    test('this month is the 1st to the same day of last month', () {
      final r = previousRange(
        ReportPreset.thisMonth,
        d(2026, 11, 1),
        d(2026, 11, 29),
      );
      expect(r.from, d(2026, 10, 1));
      expect(r.to, d(2026, 10, 29));
    });

    test('this month crosses January to December', () {
      final r = previousRange(
        ReportPreset.thisMonth,
        d(2026, 1, 1),
        d(2026, 1, 10),
      );
      expect(r.from, d(2025, 12, 1));
      expect(r.to, d(2025, 12, 10));
    });

    test('this month is cut at the end of a shorter month', () {
      final r = previousRange(
        ReportPreset.thisMonth,
        d(2026, 3, 1),
        d(2026, 3, 31),
      );
      expect(r.from, d(2026, 2, 1));
      expect(r.to, d(2026, 2, 28));
    });

    test('custom is shifted back by its own length', () {
      final r = previousRange(
        ReportPreset.custom,
        d(2026, 6, 1),
        d(2026, 6, 10),
      );
      expect(r.from, d(2026, 5, 22));
      expect(r.to, d(2026, 5, 31));
      expect(rangeDays(r.from, r.to), 10);
    });

    test('custom over a year end', () {
      final r = previousRange(
        ReportPreset.custom,
        d(2026, 1, 1),
        d(2026, 1, 3),
      );
      expect(r.from, d(2025, 12, 29));
      expect(r.to, d(2025, 12, 31));
    });
  });

  group('trendSeries', () {
    test('an hourly trend becomes 24 slots by the hour in the label', () {
      final t = SalesTrend(
        interval: 'hour',
        points: const [
          SalesTrendPoint(
            label: '9',
            grossAmount: 5,
            netAmount: 5,
            salesCount: 1,
          ),
          SalesTrendPoint(
            label: '14:00',
            grossAmount: 7,
            netAmount: 7,
            salesCount: 2,
          ),
        ],
      );
      final s = trendSeries(t, money: true);
      expect(s.values.length, 24);
      expect(s.values[9], 5);
      expect(s.values[14], 7);
      expect(s.counts[14], 2);
    });

    test('the cashier series is counts', () {
      final s = trendSeries(weekReport().trend, money: false);
      expect(s.values.first, 20);
    });
  });

  group('computeInsights', () {
    test('best day, refunds change and the busiest hours', () {
      final r = weekReport();
      final prev = weekReport(refundAmount: 1500, refundCount: 3);
      final i = computeInsights(r, prev, money: true);
      expect(i.map((e) => e.kind), [
        InsightKind.bestDay,
        InsightKind.refunds,
        InsightKind.peakWindow,
      ]);
      expect(i[0].day, DateTime(2026, 11, 27));
      // 12600 against the median of the others (7350): 71% above.
      expect(i[0].pct, 71);
      expect(i[1].refundTrend, RefundTrend.up);
      expect(i[1].pct, 116);
      expect(i[2].hour, 18);
    });

    test('no refunds insight without a previous period', () {
      final i = computeInsights(weekReport(), null, money: true);
      expect(i.any((e) => e.kind == InsightKind.refunds), isFalse);
    });

    test('best day needs two other days with sales', () {
      final r = weekReport(net: [0, 0, 0, 0, 12600, 9000, 0]);
      final i = computeInsights(r, null, money: true);
      expect(i.any((e) => e.kind == InsightKind.bestDay), isFalse);
    });

    test('a flat week has no best day', () {
      final r = weekReport(net: [100, 100, 100, 100, 105, 100, 100]);
      final i = computeInsights(r, null, money: true);
      expect(i.any((e) => e.kind == InsightKind.bestDay), isFalse);
    });

    test('refunds that appear where there were none', () {
      final i = computeInsights(
        weekReport(),
        weekReport(refundAmount: 0, refundCount: 0),
        money: true,
      );
      expect(
        i.firstWhere((e) => e.kind == InsightKind.refunds).refundTrend,
        RefundTrend.appeared,
      );
    });

    test('at most three lines', () {
      expect(
        computeInsights(
          weekReport(),
          weekReport(refundAmount: 1),
          money: true,
          max: 2,
        ).length,
        2,
      );
    });
  });

  group('products', () {
    test('three orders; slow movers are the lowest of the list', () {
      final p = weekReport().topProducts;
      expect(sortProducts(p, ProductSort.byValue).first.productId, 'p1');
      expect(sortProducts(p, ProductSort.byQuantity).first.productId, 'p1');
      expect(sortProducts(p, ProductSort.slowMovers).first.productId, 'p4');
    });
  });

  test('a cached report reads back the same', () {
    final r = weekReport();
    final back = SalesReportDto.fromJson(r.toJson()).toDomain();
    expect(back.summary.netSalesAmount, r.summary.netSalesAmount);
    expect(back.trend.points.length, 7);
    expect(back.topProducts.first.name, 'Brown sugar 1 kg');
    expect(back.paymentMethods.length, 3);
    expect(back.peakHours.length, 24);
    expect(back.rangeFrom, '2026-11-23');
  });
}
