import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_format.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_today_card.dart';
import 'package:amana_pos/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/sync_pill.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/business_clock_registration.dart';

Widget _app(Widget child, {String locale = 'en'}) => MaterialApp(
  theme: AppTheme.light,
  locale: Locale(locale),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Material(child: child),
);

void main() {
  useBusinessClock();

  test('homeQty keeps fractional quantities', () {
    expect(homeQty(3), '3');
    expect(homeQty(0.25), '0.25');
    expect(homeQty(1.5), '1.5');
    expect(homeQty(0.125), '0.125');
  });

  final points = [
    for (var h = 8; h < 16; h++)
      SparklinePoint(
        label: '${h.toString().padLeft(2, '0')}:00',
        amount: h == 14 ? 300 : 0,
        salesCount: h == 14 ? 1 : 0,
      ),
  ];

  testWidgets('a refund hour hangs below the zero line without overflow', (
    t,
  ) async {
    final negative = [
      for (var h = 8; h < 18; h++)
        SparklinePoint(
          label: '${h.toString().padLeft(2, '0')}:00',
          amount: h == 10 ? 1200 : (h == 14 ? -5280 : 0),
          salesCount: h == 10 ? 3 : 0,
        ),
    ];
    await t.pumpWidget(
      _app(
        SizedBox(
          width: 360,
          child: HourlyBars(points: negative, isToday: false),
        ),
        locale: 'ar',
      ),
    );
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.byType(HourlyBars), findsOneWidget);
  });

  for (final locale in ['en', 'ar']) {
    testWidgets(
      'chart speaks one summary and hides its tick numbers ($locale)',
      (t) async {
        final handle = t.ensureSemantics();
        await t.pumpWidget(
          _app(
            SizedBox(
              width: 360,
              child: HourlyBars(points: points, isToday: false),
            ),
            locale: locale,
          ),
        );
        await t.pump();
        final tr = AppLocalizations.of(t.element(find.byType(HourlyBars)))!;
        expect(
          find.bySemanticsLabel(tr.homeChartSemantics('14:00')),
          findsOneWidget,
        );
        // The tick hours are decorative: no stray numeric labels.
        expect(find.bySemanticsLabel('8'), findsNothing);
        // The business-time note is on screen.
        expect(find.textContaining('Khartoum'), findsOneWidget);
        handle.dispose();
      },
    );
  }

  testWidgets('before the first answer the pill says Checking, not Synced', (
    t,
  ) async {
    await t.pumpWidget(
      _app(Center(child: SyncPill(state: OfflineStatusState.initial()))),
    );
    await t.pump();
    final tr = AppLocalizations.of(t.element(find.byType(SyncPill)))!;
    expect(find.text(tr.posStatusChecking), findsOneWidget);
    expect(find.text(tr.posStatusSynced), findsNothing);
  });

  testWidgets('online and idle shows Synced', (t) async {
    await t.pumpWidget(
      _app(
        Center(
          child: SyncPill(
            state: OfflineStatusState.initial().copyWith(
              connectionStatus: OfflineConnectionStatus.online,
              bootstrapStatus: OfflineBootstrapStatus.success,
            ),
          ),
        ),
      ),
    );
    await t.pump();
    final tr = AppLocalizations.of(t.element(find.byType(SyncPill)))!;
    expect(find.text(tr.posStatusSynced), findsOneWidget);
  });

  testWidgets('pill and chip give a 48 dp tap area', (t) async {
    await t.pumpWidget(
      _app(Center(child: SyncPill(state: OfflineStatusState.initial()))),
    );
    final size = t.getSize(
      find.descendant(
        of: find.byType(SyncPill),
        matching: find.byType(DsTouchTarget),
      ),
    );
    expect(size.height, greaterThanOrEqualTo(48));
  });
}
