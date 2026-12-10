
import 'package:amana_pos/features/pairing/domain/pairing_service.dart';
import 'package:amana_pos/features/pairing/presentation/link_pos_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fake extends PairingService {
  _Fake() : super(Dio());
  Object? createError;
  int made = 0;
  PairingProgress progress = const PairingProgress(PairingStatus.pending);
  @override
  Future<PairingCode> create({String? businessId}) async {
    if (createError != null) throw createError!;
    made++;
    return PairingCode(
      pairingId: 'p$made',
      code: '48291$made',
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
      ttlSeconds: 300,
    );
  }

  @override
  Future<PairingProgress> status(String id) async => progress;
}

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  theme: AppTheme.withDs(AppTheme.light, isDark: false, isBigFont: false),
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: child,
);

void main() {
  test('countdown format', () {
    expect(formatCountdown(234), '3:54');
    expect(formatCountdown(-3), '0:00');
  });

  testWidgets('the code shows at once, desktop chooses, then linked', (
    t,
  ) async {
    final f = _Fake();
    await t.pumpWidget(
      _app(LinkPosScreen(service: f, pollEvery: const Duration(seconds: 1))),
    );
    await t.pump();
    await t.pump();
    expect(find.textContaining('Expires in 5:00'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);

    f.progress = const PairingProgress(
      PairingStatus.choosing,
      deviceName: 'Counter 1',
    );
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('Counter 1 connected'), findsOneWidget);

    f.progress = const PairingProgress(
      PairingStatus.used,
      deviceName: 'Counter 1',
    );
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('Counter 1 is linked'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('code expires after its time and a new code replaces it', (
    t,
  ) async {
    final f = _Fake();
    var now = DateTime(2026, 1, 1, 9);
    await t.pumpWidget(
      _app(
        LinkPosScreen(
          service: f,
          pollEvery: const Duration(hours: 1),
          now: () => now,
        ),
      ),
    );
    await t.pump();
    await t.pump();
    now = now.add(const Duration(seconds: 301));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('This code expired. Make a new one.'), findsOneWidget);
    await t.tap(find.text('New code'));
    await t.pump();
    await t.pump();
    expect(f.made, 2);
    expect(find.textContaining('Expires in'), findsOneWidget);
  });

  testWidgets('rate limit and offline show friendly messages', (t) async {
    final f = _Fake()
      ..createError = const PairingException(PairingFailure.rateLimited);
    await t.pumpWidget(_app(LinkPosScreen(service: f)));
    await t.pump();
    await t.pump();
    expect(find.text('Too many codes'), findsOneWidget);

    final g = _Fake()
      ..createError = const PairingException(PairingFailure.offline);
    await t.pumpWidget(_app(LinkPosScreen(key: UniqueKey(), service: g)));
    await t.pump();
    await t.pump();
    expect(find.text('No internet'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  test('only desktops that are not removed are tills', () {
    Till? till(String platform, {bool revoked = false}) => Till.fromJson({
      'device_id': 'd1',
      'name': 'Counter 1',
      'platform': platform,
      'revoked': revoked,
      'last_push_at': '2026-12-10T09:00:00Z',
      'last_pull_at': '2026-12-10T10:00:00Z',
      'sales_24h': 12,
      'shift_open': true,
    });
    for (final phone in ['android', 'ios', 'web']) {
      expect(till(phone), isNull);
    }
    expect(till('windows', revoked: true), isNull);
    final t = till('windows')!;
    expect(t.lastSync, DateTime.utc(2026, 12, 10, 10));
    expect(t.sales24h, 12);
    expect(t.shiftOpen, isTrue);
  });

  testWidgets('Arabic code screen shows digits and Arabic text', (t) async {
    final f = _Fake();
    await t.pumpWidget(
      _app(
        LinkPosScreen(service: f, pollEvery: const Duration(hours: 1)),
        locale: const Locale('ar'),
      ),
    );
    await t.pump();
    await t.pump();
    await t.scrollUntilVisible(find.text('رمز جديد'), 100);
    expect(find.text('رمز جديد'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });
}
