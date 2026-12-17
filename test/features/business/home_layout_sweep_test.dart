import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_payments_card.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_plan_card.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_today_card.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_top_sellers.dart';
import 'package:amana_pos/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/location_chip.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/sync_pill.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/business_clock_registration.dart';

/// Layout sweep: the Home cards and shell chips must lay out without
/// overflow at every width, text scale, language and theme the brief names.
const _widths = [320.0, 360.0, 384.0, 412.0, 800.0];
const _scales = [1.0, 1.3, 1.5, 2.0];

final _long =
    'سوبر ماركت الحاوي للمواد الغذائية والمنزلية فرع أم درمان الجديد Very Long English Name';

SparklinePoint _p(int h, double a) => SparklinePoint(
  label: '${h.toString().padLeft(2, '0')}:00',
  amount: a,
  salesCount: a > 0 ? 1 : 0,
);

DashboardSummary _summary() => DashboardSummary(
  serverTime: null,
  timezone: 'Africa/Khartoum',
  currency: 'SDG',
  scope: const DashboardScope(),
  today: const TodaySalesSummary(
    date: '2026-12-17',
    grossSalesAmount: 98765432,
    netSalesAmount: 98765432,
    salesCount: 1234,
    averageSaleAmount: 80004,
    refundAmount: 5000,
    refundCount: 3,
    cashAmount: 60000000,
    bankakAmount: 38765432,
    paymentBreakdown: [
      PaymentBreakdownItem(method: 'cash', amount: 60000000, count: 900),
      PaymentBreakdownItem(method: 'bankak', amount: 38765432, count: 300),
      PaymentBreakdownItem(method: 'credit', amount: 1, count: 1),
    ],
  ),
  shift: null,
  sparkline: SparklineSummary(
    interval: 'hour',
    points: [for (var h = 0; h < 16; h++) _p(h, h == 14 ? 300 : 0)],
    firstSaleHour: '14:00',
  ),
  topSellers: [
    TopSeller(
      productId: '1',
      name: _long,
      quantitySold: 1234.125,
      grossAmount: 98765432,
    ),
    const TopSeller(
      productId: '2',
      name: 'Apple EarPods',
      quantitySold: 0.25,
      grossAmount: 300,
    ),
  ],
  sync: const DashboardSyncInfo(
    includesPendingOfflineSales: false,
    lastCalculatedAt: null,
  ),
);

BusinessData _biz() => BusinessData(
  name: _long,
  shopCount: 2,
  shops: [
    ShopData(id: 's1', name: _long, isActive: true),
    ShopData(id: 's2', name: 'B', isActive: true),
  ],
  activeSubscription: ActiveSubscription(
    name: 'Professional plan with a long name',
    isFree: false,
    price: '120000',
    currency: 'SDG',
    billingPeriod: 'monthly',
    endDate: '2027-11-25',
    daysRemaining: 343,
    maxShops: 5,
    maxProducts: 100000,
    maxUsers: 50,
  ),
);

Widget _host(Widget child, {required String locale, required bool dark}) =>
    MaterialApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      locale: Locale(locale),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );

void main() {
  useBusinessClock();

  final cases = <String, Widget Function()>{
    'today (empty)': () => const HomeTodayCard(summary: null),
    'today (full)': () => HomeTodayCard(summary: _summary()),
    'payments': () => HomePaymentsCard(today: _summary().today),
    'top sellers': () => HomeTopSellers(sellers: _summary().topSellers),
    'plan': () => HomePlanCard(data: _biz()),
    'location chip': () => LocationChip(business: _biz(), selectedShopId: 's1'),
    'sync pill pending': () => SyncPill(
      state: OfflineStatusState.initial().copyWith(
        connectionStatus: OfflineConnectionStatus.online,
        pendingSalesCount: 123,
      ),
    ),
    'sync pill failure': () => SyncPill(
      state: OfflineStatusState.initial().copyWith(
        connectionStatus: OfflineConnectionStatus.online,
        salesSyncStatus: OfflineSalesSyncStatus.failure,
      ),
    ),
    'sync pill offline': () => SyncPill(
      state: OfflineStatusState.initial().copyWith(
        connectionStatus: OfflineConnectionStatus.offline,
        canUseAppOffline: true,
      ),
    ),
  };

  for (final entry in cases.entries) {
    for (final locale in ['en', 'ar']) {
      for (final dark in [false, true]) {
        testWidgets(
          '${entry.key} · $locale · ${dark ? 'dark' : 'light'}: no overflow '
          'at any width/scale',
          (t) async {
            for (final w in _widths) {
              for (final s in _scales) {
                t.view.physicalSize = Size(w, 900);
                t.view.devicePixelRatio = 1;
                t.platformDispatcher.textScaleFactorTestValue = s;
                await t.pumpWidget(
                  _host(entry.value(), locale: locale, dark: dark),
                );
                await t.pump();
                final err = t.takeException();
                expect(
                  err,
                  isNull,
                  reason:
                      '${entry.key} $locale w=$w scale=$s\n'
                      '${err is FlutterError ? err.toStringDeep() : err}',
                );
              }
            }
            t.view.reset();
            t.platformDispatcher.clearTextScaleFactorTestValue();
          },
        );
      }
    }
  }
}
