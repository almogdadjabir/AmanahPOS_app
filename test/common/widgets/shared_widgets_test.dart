import 'dart:async';

import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/app_confirm_sheet.dart' as ios;
import 'package:amana_pos/widgets/app_search_field.dart';
import 'package:amana_pos/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget home) => MaterialApp(
  theme: AppTheme.light,
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

/// A screen with a button that opens a confirm sheet; the result is stored.
class _Opener extends StatelessWidget {
  const _Opener({required this.open, required this.result});
  final Future<bool> Function(BuildContext) open;
  final ValueNotifier<bool?> result;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async => result.value = await open(context),
        child: const Text('open'),
      ),
    ),
  );
}

void main() {
  group('showAppConfirmSheet (AppButton sheet)', () {
    testWidgets('async confirm: spinner, double tap runs once, closes on '
        'success', (t) async {
      final gate = Completer<String?>();
      var runs = 0;
      final result = ValueNotifier<bool?>(null);
      await t.pumpWidget(
        host(
          _Opener(
            result: result,
            open: (c) => showAppConfirmSheet(
              c,
              title: 'Discard?',
              confirmLabel: 'Discard',
              onConfirm: () {
                runs++;
                return gate.future;
              },
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();

      await t.tap(find.text('Discard'));
      await t.pump();
      await t.tap(find.byType(CircularProgressIndicator));
      await t.pump();
      expect(runs, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // Cancel is blocked while the work runs.
      await t.tap(find.text('Cancel'), warnIfMissed: false);
      await t.pump();
      expect(result.value, isNull);

      gate.complete(null);
      await t.pumpAndSettle();
      expect(result.value, isTrue);
      expect(find.text('Discard?'), findsNothing);
    });

    testWidgets('failure stays inside the sheet and can be retried', (t) async {
      var calls = 0;
      final result = ValueNotifier<bool?>(null);
      await t.pumpWidget(
        host(
          _Opener(
            result: result,
            open: (c) => showAppConfirmSheet(
              c,
              title: 'Discard?',
              confirmLabel: 'Discard',
              onConfirm: () async => ++calls == 1 ? 'Server refused' : null,
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.text('Discard'));
      await t.pumpAndSettle();

      expect(find.text('Server refused'), findsOneWidget);
      expect(result.value, isNull); // still open

      await t.tap(find.text('Discard'));
      await t.pumpAndSettle();
      expect(result.value, isTrue);
      expect(calls, 2);
    });

    testWidgets('a thrown error shows the generic text, never the exception', (
      t,
    ) async {
      final result = ValueNotifier<bool?>(null);
      await t.pumpWidget(
        host(
          _Opener(
            result: result,
            open: (c) => showAppConfirmSheet(
              c,
              title: 'Discard?',
              confirmLabel: 'Discard',
              onConfirm: () async => throw StateError('db is locked'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.text('Discard'));
      await t.pumpAndSettle();
      expect(find.textContaining('db is locked'), findsNothing);
      expect(find.byKey(const ValueKey('confirm-sheet-error')), findsOneWidget);
    });

    testWidgets('sync confirm: a double tap pops the sheet only', (t) async {
      final result = ValueNotifier<bool?>(null);
      await t.pumpWidget(
        host(
          _Opener(
            result: result,
            open: (c) =>
                showAppConfirmSheet(c, title: 'T', confirmLabel: 'Yes'),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      final yes = find.text('Yes');
      await t.tap(yes);
      await t.tap(yes, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(result.value, isTrue);
      expect(find.text('open'), findsOneWidget); // the screen is still there
    });
  });

  group('showAppConfirmSheet (iOS action sheet)', () {
    testWidgets('async confirm closes on success, double tap runs once', (
      t,
    ) async {
      final gate = Completer<String?>();
      var runs = 0;
      final result = ValueNotifier<bool?>(null);
      await t.pumpWidget(
        host(
          _Opener(
            result: result,
            open: (c) => ios.showAppConfirmSheet(
              c,
              title: 'T',
              message: 'M',
              confirmLabel: 'Delete',
              onConfirm: () {
                runs++;
                return gate.future;
              },
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete'));
      await t.pump();
      await t.tap(find.byType(CircularProgressIndicator));
      await t.pump();
      expect(runs, 1);
      gate.complete(null);
      await t.pumpAndSettle();
      expect(result.value, isTrue);
    });

    testWidgets('failure is shown in the sheet and the sheet stays', (t) async {
      final result = ValueNotifier<bool?>(null);
      await t.pumpWidget(
        host(
          _Opener(
            result: result,
            open: (c) => ios.showAppConfirmSheet(
              c,
              title: 'T',
              message: 'M',
              confirmLabel: 'Delete',
              onConfirm: () async => 'Cannot delete',
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(find.text('Cannot delete'), findsOneWidget);
      expect(result.value, isNull);
    });
  });

  group('AppSearchField debounce', () {
    testWidgets('fires once after the pause; submit flushes; clear is '
        'immediate', (t) async {
      final c = TextEditingController();
      final seen = <String>[];
      await t.pumpWidget(
        host(
          Scaffold(
            body: AppSearchField(
              controller: c,
              hint: 'Search',
              debounce: const Duration(milliseconds: 250),
              onChanged: seen.add,
            ),
          ),
        ),
      );
      await t.enterText(find.byType(TextField), 'm');
      await t.enterText(find.byType(TextField), 'mi');
      await t.enterText(find.byType(TextField), 'mil');
      await t.pump(const Duration(milliseconds: 100));
      expect(seen, isEmpty);
      await t.pump(const Duration(milliseconds: 200));
      expect(seen, ['mil']);

      await t.enterText(find.byType(TextField), 'milk');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pump();
      expect(seen, ['mil', 'milk']);
      await t.pump(const Duration(milliseconds: 400));
      expect(seen, ['mil', 'milk']); // the flushed timer did not fire again

      await t.enterText(find.byType(TextField), 'x');
      await t.tap(find.byIcon(PhosphorIconsFill.xCircle));
      await t.pump();
      expect(seen.last, ''); // immediate, not debounced
      expect(c.text, '');
      await t.pump(const Duration(milliseconds: 400));
      expect(seen.last, '');
    });

    testWidgets('no debounce keeps the per-keystroke behaviour', (t) async {
      final c = TextEditingController();
      final seen = <String>[];
      await t.pumpWidget(
        host(
          Scaffold(
            body: AppSearchField(
              controller: c,
              hint: 'Search',
              onChanged: seen.add,
            ),
          ),
        ),
      );
      await t.enterText(find.byType(TextField), 'a');
      await t.enterText(find.byType(TextField), 'ab');
      expect(seen, ['a', 'ab']);
    });
  });
}
