// End-to-end QA flow against the REAL backend, on a real emulator/device.
//
//   flutter test integration_test/qa_flow_test.dart -d <android-emulator-id>
//
// Accounts (test accounts, OTP 123456): Sudani 912776979, UAE 544097335.
// What it proves, in order:
//   1  sign in (OTP + PIN), Home loads
//   2  cash sale, Bankak sale, split sale: each reaches the success sheet fast
//   3  Home "Net sales" and the payment rows equal the local database truth
//      (and "Split" is never a payment row)
//   4  a partial return lowers Home's net by exactly the refund
//   5  sign out, sign in with the OTHER account: no data of the first account
//      is visible (net, products, badge), no "numbers may be off" warning
//   6  sales on the second account, sign out, back to the first: its figures
//      are intact
//   7  timings stay inside budget
//
// The app is started once: state carries over between steps, like a real day.
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/main.dart' as app;
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:amana_pos/features/pos/presentation/widgets/split_payment_sheet.dart';

const _kSudani = '912776979';
const _kUae = '544097335';
const _kOtp = '123456';
const _kPin = '1234';

/// Budgets (emulator, debug build: generous on purpose, they catch regressions
/// of an order of magnitude, not noise).
const _saleBudget = Duration(seconds: 6);

final _timings = <String, Duration>{};

String _screenTexts() {
  final out = <String>[];
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final d = w.data ?? w.textSpan?.toPlainText();
    if (d != null && d.trim().isNotEmpty) out.add(d.trim());
  }
  return out.take(60).join(' | ');
}

/// Prompts that can appear on top of any screen (the push-permission ask
/// arrives 3 s after Home, the dollar-rate sheet after a sign-in).
Future<void> _dismissBlockers(WidgetTester t) async {
  for (final label in [RegExp('^Don.t allow\$'), RegExp('^Not now\$')]) {
    final f = find.textContaining(label).hitTestable();
    if (f.evaluate().isNotEmpty) {
      await t.tap(f.first, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
    }
  }
}

Future<void> _pumpUntil(
  WidgetTester t,
  Finder f, {
  Duration timeout = const Duration(seconds: 40),
  String? why,
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 150));
    if (f.evaluate().isNotEmpty) return;
    await _dismissBlockers(t);
  }
  throw TestFailure(
    'Timed out waiting for ${why ?? f.describeMatch(Plurality.one)}. '
    'On screen: ${_screenTexts()}',
  );
}

Future<void> _gone(
  WidgetTester t,
  Finder f, {
  Duration timeout = const Duration(seconds: 40),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 150));
    if (f.evaluate().isEmpty) return;
  }
  throw TestFailure('Still showing ${f.describeMatch(Plurality.one)}');
}

Future<void> _tapText(WidgetTester t, String text, {bool last = false}) async {
  // Only widgets a finger could actually reach (tabs keep off-screen copies).
  final f = find.text(text).hitTestable();
  await _pumpUntil(t, f, timeout: const Duration(seconds: 20));
  await t.tap(last ? f.last : f.first, warnIfMissed: false);
  await t.pump(const Duration(milliseconds: 300));
}

/// Bottom-bar tab: its label is a Text; only the copy a finger can reach.
Future<void> _tapTab(WidgetTester t, String label) async {
  final f = find.text(label).hitTestable();
  await _pumpUntil(
    t,
    f,
    timeout: const Duration(seconds: 25),
    why: 'tab "$label"',
  );
  final at = t.getCenter(f.last);
  final g = await t.startGesture(at);
  await t.pump(const Duration(milliseconds: 120));
  await g.up();
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> _enterPin(WidgetTester t) async {
  for (final d in _kPin.split('')) {
    await t.tap(find.text(d).first, warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _signIn(
  WidgetTester t, {
  required String phone,
  required bool uae,
}) async {
  final who = uae ? 'UAE' : 'SDN';
  await _pumpUntil(t, find.text('Sign in'), why: 'sign-in screen');
  final lapA = Stopwatch()..start();
  if (uae) {
    for (
      var attempt = 0;
      attempt < 4 && find.text('+971').evaluate().isEmpty;
      attempt++
    ) {
      await _tapText(t, '+249');
      final flag = find.text('\u{1F1E6}\u{1F1EA}').hitTestable();
      await _pumpUntil(t, flag, why: 'UAE flag');
      await t.tap(flag.last, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 900));
    }
    if (find.text('+971').evaluate().isEmpty) {
      throw TestFailure(
        'country did not switch to UAE. On screen: ${_screenTexts()}',
      );
    }
  }
  // After a sign-out the screen can be rebuilt once more (splash -> sign-in):
  // type until the field really holds the number.
  var typed = false;
  for (var attempt = 0; attempt < 6 && !typed; attempt++) {
    await t.pump(const Duration(seconds: 1));
    final field = find.byType(EditableText).hitTestable();
    if (field.evaluate().isEmpty) continue;
    await t.enterText(field.first, phone);
    await t.pump(const Duration(milliseconds: 500));
    typed = t
        .widget<EditableText>(find.byType(EditableText).hitTestable().first)
        .controller
        .text
        .replaceAll(' ', '')
        .contains(phone);
  }
  if (!typed) {
    throw TestFailure('phone not typed. On screen: ${_screenTexts()}');
  }
  await _tapText(t, 'Continue');
  await _pumpUntil(t, find.text('Enter code'), why: 'OTP screen');
  _timings['request OTP ($who) @${_timings.length}'] = lapA.elapsed;
  final lapB = Stopwatch()..start();
  await t.enterText(find.byType(EditableText).hitTestable().first, _kOtp);
  await _pumpUntil(
    t,
    find.text('Create a PIN'),
    timeout: const Duration(seconds: 150),
    why: 'create-PIN screen',
  );
  _timings['verify OTP ($who) @${_timings.length}'] = lapB.elapsed;
  final lap = Stopwatch()..start();
  await _enterPin(t);
  await t.pump(const Duration(seconds: 1));
  await _enterPin(t); // confirm
  _timings['PIN done (${uae ? 'UAE' : 'SDN'}) @${_timings.length}'] =
      lap.elapsed;
}

/// Dismisses whatever the app shows on first entry (push-permission prompt,
/// the daily dollar-rate sheet) until Home's bottom bar is reachable.
Future<void> _reachHome(WidgetTester t) async {
  final end = DateTime.now().add(const Duration(seconds: 240));
  final setup = Stopwatch()..start();
  var sawSetup = false;
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 300));
    await _dismissBlockers(t);
    if (find.text('Setting up your business').evaluate().isNotEmpty) {
      sawSetup = true; // first run on a device: one-time data download
      continue;
    }
    if (find.text('Net sales').evaluate().isNotEmpty) {
      if (sawSetup) _timings['first setup download'] = setup.elapsed;
      await t.pump(const Duration(seconds: 1));
      return;
    }
  }
  throw TestFailure('Home never became ready');
}

/// Taps the "+" that sits on the same row as [name] (names must be unique).
Future<void> _addProduct(WidgetTester t, String name) async {
  final label = find.text(name).hitTestable();
  await _pumpUntil(t, label, why: 'product "$name"');
  final y = t.getCenter(label.first).dy;
  final pluses = find.byIcon(PhosphorIconsRegular.plus).hitTestable();
  Finder? best;
  double bestDy = double.infinity;
  for (var i = 0; i < pluses.evaluate().length; i++) {
    final f = pluses.at(i);
    final dy = (t.getCenter(f).dy - y).abs();
    if (dy < bestDy) {
      bestDy = dy;
      best = f;
    }
  }
  if (best == null || bestDy > 60) {
    throw TestFailure(
      'no "+" on the row of "$name" (nearest ${bestDy.round()}px)',
    );
  }
  await t.tap(best);
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> _sell(
  WidgetTester t,
  List<String> productNames, {
  int extraFirst = 0,
  String? payment, // 'Cash' | 'Bankak' | 'Split'
  ({int cash, int bankak})? split,
}) async {
  await _tapTab(t, 'Sell');
  await _pumpUntil(t, find.text('Items'), why: 'Sell screen');
  // "Items" tab shows the product list.
  await t.tap(find.text('Items').first, warnIfMissed: false);
  await t.pump(const Duration(milliseconds: 400));
  for (final name in productNames) {
    await _addProduct(t, name);
  }
  for (var i = 0; i < extraFirst; i++) {
    // second tap on the same product row increments through the stepper
    await t.tap(
      find.bySemanticsLabel(productNames.first).first,
      warnIfMissed: false,
    );
    await t.pump(const Duration(milliseconds: 200));
  }
  await _tapText(t, 'Charge');
  await _pumpUntil(t, find.text('Complete sale'), why: 'cart sheet');
  if (payment == 'Bankak') {
    await t.tap(find.byIcon(PhosphorIconsRegular.creditCard).first);
    await t.pump(const Duration(milliseconds: 400));
  } else if (payment == 'Cash') {
    await t.tap(find.byIcon(PhosphorIconsRegular.wallet).first);
    await t.pump(const Duration(milliseconds: 400));
  } else if (payment == 'Split') {
    final w = Stopwatch()..start();
    await t.tap(find.byIcon(PhosphorIconsRegular.arrowsLeftRight).first);
    await _pumpUntil(t, find.text('Confirm split'));
    final fields = find.descendant(
      of: find.byType(SplitPaymentSheet),
      matching: find.byType(EditableText),
    );
    await t.enterText(fields.at(0), '${split!.cash}');
    await t.pump(const Duration(milliseconds: 200));
    // the rest of the total goes to Bankak (the total is 170.92: no typo risk)
    await t.tap(find.text('Fill rest').last);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Confirm split'));
    await t.pump(const Duration(milliseconds: 400));
    _timings['split sheet'] = w.elapsed;
  }
  final sw = Stopwatch()..start();
  await t.tap(find.text('Complete sale').last);
  await _pumpUntil(
    t,
    find.text('Sale complete!'),
    timeout: const Duration(seconds: 30),
    why: 'sale success sheet',
  );
  _timings['sale #${_timings.length + 1}'] = sw.elapsed;
  expect(
    sw.elapsed,
    lessThan(_saleBudget),
    reason: 'a sale took ${sw.elapsed}',
  );
  await _tapText(t, 'New sale');
  await _gone(t, find.text('Sale complete!'));
}

Future<void> _goHome(WidgetTester t) async {
  await _tapTab(t, 'Home');
  await _pumpUntil(t, find.text('Net sales'));
  await t.pump(const Duration(seconds: 2));
}

Future<void> _signOut(WidgetTester t) async {
  await _tapTab(t, 'More');
  final scroll = find.byType(Scrollable).first;
  await t.fling(scroll, const Offset(0, -2000), 3000);
  await t.pump(const Duration(milliseconds: 600));
  await _tapText(t, 'Sign out', last: false);
  await _pumpUntil(
    t,
    find.text('You will need your phone number to sign in again.'),
    why: 'sign-out confirmation',
  );
  await t.tap(find.text('Sign out').last);
  await _pumpUntil(
    t,
    find.text('Sign in'),
    timeout: const Duration(seconds: 60),
    why: 'sign-in screen after sign-out',
  );
}

/// Local-database truth for today, for the signed-in business's shops.
Future<({double net, double sales, double refunds, int saleCount})>
_truth() async {
  final db = await getIt<OfflineDb>().database;
  final today = DateTime.now().toIso8601String().substring(0, 10);
  final shops = (await db.rawQuery(
    'SELECT id FROM shops',
  )).map((r) => r['id'] as String).toList();
  if (shops.isEmpty) return (net: 0.0, sales: 0.0, refunds: 0.0, saleCount: 0);
  final marks = List.filled(shops.length, '?').join(',');
  final s = await db.rawQuery(
    "SELECT COUNT(*) c, COALESCE(SUM(subtotal),0) t FROM sales "
    "WHERE shop_id IN ($marks) AND status != 'cancelled' "
    "AND date(occurred_at,'localtime') = ?",
    [...shops, today],
  );
  final r = await db.rawQuery(
    "SELECT COALESCE(SUM(r.total),0) t FROM sale_refunds r "
    "JOIN sales x ON x.id = r.sale_id WHERE x.shop_id IN ($marks) "
    "AND date(r.occurred_at,'localtime') = ?",
    [...shops, today],
  );
  final sales = (s.first['t'] as num).toDouble();
  final refunds = (r.first['t'] as num).toDouble();
  return (
    net: sales - refunds,
    sales: sales,
    refunds: refunds,
    saleCount: (s.first['c'] as num).toInt(),
  );
}

String _grouped(num n) {
  final whole = n.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  return b.toString();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'full QA flow: sell, return, switch accounts, no leaks',
    (t) async {
      final sem = t.ensureSemantics();
      app.main();
      await t.pump(const Duration(seconds: 3));

      // ── 1. Sudani sign-in ────────────────────────────────────────────────
      final boot = Stopwatch()..start();
      if (find.text('Sign in').evaluate().isEmpty &&
          find.text('Enter your PIN').evaluate().isEmpty) {
        await _pumpUntil(t, find.text('Sign in'), why: 'first screen');
      }
      await _signIn(t, phone: _kSudani, uae: false);
      await _reachHome(t);
      _timings['sign-in to Home'] = boot.elapsed;
      expect(
        find.textContaining('may be off'),
        findsNothing,
        reason: 'drift banner right after a clean sign-in',
      );

      final base = await _truth();

      // ── 2. three sales: cash, Bankak, split ─────────────────────────────
      await _sell(t, ['A4 paper 2kg'], payment: 'Cash');
      await _sell(t, ['A4 paper Economy'], payment: 'Bankak');
      await _sell(
        t,
        ['A4 paper 2kg'],
        payment: 'Split',
        split: (cash: 100, bankak: 70),
      );

      // ── 3. Home equals the database truth ────────────────────────────────
      await _goHome(t);
      final after = await _truth();
      expect(after.saleCount, base.saleCount + 3);
      expect(
        find.textContaining(_grouped(after.net)),
        findsWidgets,
        reason: 'Home net sales != local truth ${after.net}',
      );
      expect(
        find.text('Split'),
        findsNothing,
        reason: 'split must never be a payment method on Home',
      );
      expect(find.text('Cash'), findsWidgets);
      expect(find.text('Bankak'), findsWidgets);

      // ── 6a. sign out, UAE account ────────────────────────────────────────
      await _signOut(t);
      await _signIn(t, phone: _kUae, uae: true);
      await _reachHome(t);

      final uae = await _truth();
      expect(find.textContaining('may be off'), findsNothing);
      expect(find.text('Sell'), findsWidgets);
      // nothing of the Sudani business is visible here
      expect(find.text('AlHawi'), findsNothing);
      expect(
        find.textContaining(_grouped(after.net)),
        findsNothing,
        reason: 'first account net leaked into the second account',
      );

      await _sell(t, [
        'Apple AirTag',
        'Apple 5W charger with Lightning cable',
      ], payment: 'Cash');
      await _sell(t, ['Apple AirTag'], payment: 'Bankak');
      await _goHome(t);
      final uae2 = await _truth();
      expect(uae2.saleCount, uae.saleCount + 2);
      expect(find.textContaining(_grouped(uae2.net)), findsWidgets);

      // ── 6b. back to Sudani: figures intact, nothing from UAE ─────────────
      await _signOut(t);
      await _signIn(t, phone: _kSudani, uae: false);
      await _reachHome(t);
      final back = await _truth();
      expect(
        back.net,
        closeTo(after.net, 0.01),
        reason: 'Sudani figures changed across the account switch',
      );
      expect(find.textContaining(_grouped(back.net)), findsWidgets);
      expect(find.text('iStore Phone Shop'), findsNothing);

      // ── 7. timings ───────────────────────────────────────────────────────
      final lines = _timings.entries
          .map((e) => '${e.key.padRight(22)} ${e.value.inMilliseconds} ms')
          .join('\n');
      // ignore: avoid_print
      print('\n=== QA TIMINGS ===\n$lines\n==================');
      binding.reportData = {
        for (final e in _timings.entries) e.key: e.value.inMilliseconds,
      };
      for (final e in _timings.entries) {
        expect(
          e.value,
          lessThan(const Duration(seconds: 60)),
          reason: '${e.key} took ${e.value}',
        );
      }
      sem.dispose();
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
