import 'dart:io';

import 'package:amana_pos/features/main_screen/presentation/exit_confirm_scope.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Locale locale) => MaterialApp(
  theme: AppTheme.withDs(AppTheme.light, isDark: false, isBigFont: false),
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: const ExitConfirmScope(child: Scaffold(body: Text('home'))),
);

/// Records what the app asks the platform to do.
List<String> _recordExits(WidgetTester t) {
  final calls = <String>[];
  final messenger = t.binding.defaultBinaryMessenger;
  const native = MethodChannel('amana_pos/app');
  messenger.setMockMethodCallHandler(native, (c) async {
    calls.add('native:${c.method}');
    return null;
  });
  messenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
    if (c.method == 'SystemNavigator.pop') calls.add('system:pop');
    return null;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(native, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });
  return calls;
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

void main() {
  testWidgets('back asks first and does not leave the app', (t) async {
    final calls = _recordExits(t);
    await t.pumpWidget(_app(const Locale('en')));
    await _back(t);

    expect(find.text('Close AmanaPOS?'), findsOneWidget);
    expect(find.text('home'), findsOneWidget);
    expect(calls, isEmpty);
  });

  testWidgets('Yes closes the app natively on Android', (t) async {
    final calls = _recordExits(t);
    await t.pumpWidget(_app(const Locale('en')));
    await _back(t);
    await t.tap(find.text('Yes'));
    await t.pumpAndSettle();

    expect(calls, ['native:exit']);
  });

  testWidgets('No keeps the app as it was', (t) async {
    final calls = _recordExits(t);
    await t.pumpWidget(_app(const Locale('en')));
    await _back(t);
    await t.tap(find.text('No'));
    await t.pumpAndSettle();

    expect(find.text('Close AmanaPOS?'), findsNothing);
    expect(find.text('home'), findsOneWidget);
    expect(calls, isEmpty);
  });

  testWidgets('a second back only dismisses the question', (t) async {
    final calls = _recordExits(t);
    await t.pumpWidget(_app(const Locale('en')));
    await _back(t);
    await _back(t);

    expect(find.text('Close AmanaPOS?'), findsNothing);
    expect(calls, isEmpty);
  });

  testWidgets('Arabic question', (t) async {
    _recordExits(t);
    await t.pumpWidget(_app(const Locale('ar')));
    await _back(t);

    expect(find.text('هل تريد إغلاق أمانة؟'), findsOneWidget);
    expect(find.text('نعم'), findsOneWidget);
    expect(find.text('لا'), findsOneWidget);
  });

  testWidgets(
    'other platforms use the system pop',
    (t) async {
      final calls = _recordExits(t);
      await t.pumpWidget(_app(const Locale('en')));
      await _back(t);
      await t.tap(find.text('Yes'));
      await t.pumpAndSettle();

      expect(calls, ['system:pop']);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  test('wiring: main screen is guarded, Android really finishes', () {
    expect(
      File(
        'lib/features/main_screen/presentation/main_screen.dart',
      ).readAsStringSync(),
      contains('ExitConfirmScope('),
    );
    final activity = File(
      'android/app/src/main/kotlin/com/amanapos/MainActivity.kt',
    ).readAsStringSync();
    expect(activity, contains('"amana_pos/app"'));
    expect(activity, contains('finishAndRemoveTask()'));
  });
}
