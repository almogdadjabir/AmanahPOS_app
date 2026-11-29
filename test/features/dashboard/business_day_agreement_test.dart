import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/dashboard/data/local/local_dashboard_queries.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_history.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_report.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/report_range_math.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/l10n/app_localizations_en.dart';
import 'package:amana_pos/core/time/business_day.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/sync/support/test_db.dart';
import '../pos/support/sale_fixture.dart';
import 'support/feed_sale.dart';

const _biz = '99999999-9999-4999-8999-999999999999';

/// The business sits in each of these zones while the machine running the
/// suite may be anywhere: nothing may depend on the device zone.
const _zones = ['Africa/Khartoum', 'Asia/Dubai', 'Africa/Nairobi', 'UTC'];

/// 2026-11-29 is a Sunday, so "this week" reaches back to Monday the 23rd.
final _today = BusinessDay.parse('2026-11-29');

/// [hour]:[minute] on business day [day], as the UTC instant stored.
DateTime _at(String zone, BusinessDay day, int hour, int minute) =>
    day.startUtc(zone).add(Duration(hours: hour, minutes: minute));

Future<void> _pull(SaleFixture f, String id, DateTime at) =>
    pullSale(f, id, feedSale(id, at.toIso8601String()));

void main() {
  for (final zone in _zones) {
    group('business in $zone', () {
      late SaleFixture f;
      late BusinessClock clock;

      setUp(() async {
        f = await SaleFixture.on(await openTestDb());
        await f.seedShop(kShop, businessId: _biz);
        // Late evening of the 29th, business time.
        final now = _at(zone, _today, 23, 45);
        clock = BusinessClock(timezone: () => zone, now: () => now);
        await _pull(f, 'yesterday', _at(zone, _today.addDays(-1), 23, 30));
        await _pull(f, 'after-midnight', _at(zone, _today, 0, 30));
        await _pull(f, 'noon', _at(zone, _today, 12, 0));
        await _pull(f, 'before-midnight', _at(zone, _today, 23, 30));
      });

      tearDown(() async {
        f.notifier.dispose();
        await f.db.close();
      });

      LocalDashboardQueries home() => LocalDashboardQueries(
        db: f.odb,
        notifier: f.notifier,
        clock: clock,
        tenantId: () => _biz,
      );

      LocalSalesReport reports() =>
          LocalSalesReport(db: f.odb, tenantId: () => _biz);

      LocalSalesHistory history() =>
          LocalSalesHistory(db: f.odb, tenantId: () => _biz);

      test('Home, a today report and a today history filter agree', () async {
        final range = resolveRange(
          ReportPreset.today,
          _today,
          customRange: null,
        );
        final homeToday = (await home().watchToday(shopId: null).first).today;
        final report = await reports().build(
          from: range.from,
          to: range.to,
          timezone: clock.zone,
        );
        final list = await history().page(
          page: 1,
          dateFrom: range.from,
          dateTo: range.to,
          timezone: clock.zone,
        );

        expect(homeToday.salesCount, 3);
        expect(homeToday.grossSalesAmount, 3000);
        expect(report.summary.salesCount, 3);
        expect(report.summary.grossSalesAmount, 3000);
        expect(list.totalCount, 3);
        expect(report.trend.points[0].salesCount, 1); // 00:30
        expect(report.trend.points[12].salesCount, 1); // 12:00
        expect(report.trend.points[23].salesCount, 1); // 23:30
      });

      test('a multi-day report and history agree on the day buckets', () async {
        final range = resolveRange(
          ReportPreset.thisWeek,
          _today,
          customRange: null,
        );
        final report = await reports().build(
          from: range.from,
          to: range.to,
          timezone: clock.zone,
        );
        final list = await history().page(
          page: 1,
          dateFrom: range.from,
          dateTo: range.to,
          timezone: clock.zone,
        );

        expect(report.summary.salesCount, 4);
        expect(list.totalCount, 4);
        expect(
          {
            for (final p in report.trend.points)
              if (p.salesCount > 0) p.label: p.salesCount,
          },
          {'2026-11-28': 1, '2026-11-29': 3},
        );
      });

      test('History day labels and times use the business clock', () async {
        final list = await history().page(page: 1, timezone: clock.zone);
        final tr = AppLocalizationsEn();
        final labels = {
          for (final s in list.items)
            s.id: saleDayLabelAt(tr, 'en', clock, s.createdAt),
        };
        final times = {
          for (final s in list.items) s.id: saleTimeAt(clock, s.createdAt),
        };

        expect(labels, {
          'yesterday': 'Yesterday',
          'after-midnight': 'Today',
          'noon': 'Today',
          'before-midnight': 'Today',
        });
        expect(times, {
          'yesterday': '23:30',
          'after-midnight': '00:30',
          'noon': '12:00',
          'before-midnight': '23:30',
        });
        expect(
          labels.values.where((l) => l == 'Today').length,
          (await home().watchToday(shopId: null).first).today.salesCount,
        );
      });
    });
  }
}
