import 'package:amana_pos/features/cart/presentation/cash_tender.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

BigInt c(int v) => BigInt.from(v);

void main() {
  test('1,750 due, 2,000 given: change 250, nothing remaining', () {
    final t = CashTender(c(175000), c(200000));
    expect(t.enough, isTrue);
    expect(t.changeCents, c(25000));
    expect(t.remainingCents, BigInt.zero);
  });

  test('less than due is not enough and reports what remains', () {
    final t = CashTender(c(17531), c(10000));
    expect(t.enough, isFalse);
    expect(t.remainingCents, c(7531));
    expect(t.changeCents, BigInt.zero);
  });

  test('nothing entered never blocks and has no change', () {
    final t = CashTender(c(17531), null);
    expect(t.entered, isFalse);
    expect(t.enough, isTrue);
    expect(t.changeCents, BigInt.zero);
  });

  test('suggestions start exact, rise, and never repeat or fall below due', () {
    final due = c(17531);
    final s = tenderSuggestions(due);
    expect(s.first, due);
    expect(s.toSet().length, s.length);
    expect(s.every((v) => v >= due), isTrue);
    expect(s, contains(c(50000)));
    expect(tenderSuggestions(BigInt.zero), isEmpty);
    expect(tenderSuggestions(c(100000)).first, c(100000));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('12,000,000 due fits 320dp at ${scale}x text, no overflow', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 700);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: dsThemeData(
            mode: DsThemeMode.light,
            scale: DsTypeScale.regular,
          ),
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(
              c,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CashTenderSection(
                dueCents: BigInt.from(1200000000),
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await t.enterText(find.byType(TextField), '12500000.50');
      await t.pump();
      expect(t.takeException(), isNull);
      // Full width field, not the compact 88.
      expect(t.getSize(find.byType(TextField)).width, greaterThan(200));
    });
  }
}
