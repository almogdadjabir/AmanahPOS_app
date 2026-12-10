import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/core/sync/outbox/outbox_entry.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:amana_pos/features/sync/presentation/bloc/sync_badge_cubit.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/features/sync/presentation/bloc/pending_sync_bloc.dart';
import 'package:amana_pos/features/sync/presentation/pending_sync_screen.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBloc extends MockBloc<PendingSyncEvent, PendingSyncState>
    implements PendingSyncBloc {}

/// Review M2: the pending screen shows refusals / failures, has a sync-all
/// button, an empty state, and formats sale totals as money.
void main() {
  setUpAll(() => registerFallbackValue(const OnPendingSyncLoad()));
  setUp(() async {
    await getIt.reset();
    getIt.registerSingletonAsync<SyncBadgeCubit>(
      () async => SyncBadgeCubit(
        status: const Stream<SyncStatus>.empty(),
        initial: const SyncStatus(),
        unsyncedCount: () async => 0,
      ),
    );
    await getIt.allReady();
  });
  tearDown(() => getIt.reset());

  PendingSyncRow row({
    required String id,
    OutboxStatus status = OutboxStatus.pending,
    String? total,
    bool otherScope = false,
    int attempts = 0,
  }) => PendingSyncRow(
    entry: OutboxEntry(
      mutationId: id,
      entity: 'sale',
      op: 'create',
      entityId: 'sale-$id',
      occurredAt: DateTime.utc(2026),
      payload: const {},
      status: status,
      scope: otherScope ? 'u2|t' : 'u1|t',
      attempts: attempts,
    ),
    label: 'L-$id',
    total: total,
    otherScope: otherScope,
  );

  Widget wrap(PendingSyncBloc bloc, {Locale locale = const Locale('en')}) =>
      MaterialApp(
        navigatorKey: Constants.navigatorKey,
        theme: AppTheme.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<PendingSyncBloc>.value(
          value: bloc,
          child: const PendingSyncScreen(),
        ),
      );

  Future<void> pump(WidgetTester t, Widget w) async {
    await t.pumpWidget(w);
    await t.pump(const Duration(milliseconds: 50));
  }

  Finder inSheet(String text) => find.descendant(
    of: find.byType(DsAlertDialog),
    matching: find.text(text),
  );

  testWidgets('empty list shows the all-synced empty state', (t) async {
    final bloc = _MockBloc();
    whenListen(
      bloc,
      const Stream<PendingSyncState>.empty(),
      initialState: const PendingSyncState(status: PendingSyncStatus.loaded),
    );
    await pump(t, wrap(bloc));
    expect(find.text('Everything is sent'), findsOneWidget);
  });

  testWidgets('sync-all is shown for own rejected rows and dispatches '
      'OnPendingSyncRetryAll; totals are formatted as money', (t) async {
    final bloc = _MockBloc();
    whenListen(
      bloc,
      const Stream<PendingSyncState>.empty(),
      initialState: PendingSyncState(
        status: PendingSyncStatus.loaded,
        rows: [
          row(id: 'a', status: OutboxStatus.rejected, total: '26400.00'),
          row(id: 'b'),
        ],
      ),
    );
    await pump(t, wrap(bloc));
    expect(find.textContaining('26,400 SDG'), findsOneWidget);
    expect(find.textContaining('26400.00'), findsNothing);
    await t.tap(find.text('Send now'));
    verify(() => bloc.add(const OnPendingSyncRetryAll())).called(1);
  });

  testWidgets('a refused waiting row explains itself in the app language', (
    t,
  ) async {
    final bloc = _MockBloc();
    whenListen(
      bloc,
      const Stream<PendingSyncState>.empty(),
      initialState: PendingSyncState(
        status: PendingSyncStatus.loaded,
        rows: [row(id: 'a')],
      ),
    );
    await pump(t, wrap(bloc, locale: const Locale('ar')));
    // Waiting rows can be synced too, not only rejected ones.
    expect(find.text('أرسل الآن'), findsOneWidget);
  });

  testWidgets('sync-all needs a row of this account', (t) async {
    final bloc = _MockBloc();
    whenListen(
      bloc,
      const Stream<PendingSyncState>.empty(),
      initialState: PendingSyncState(
        status: PendingSyncStatus.loaded,
        rows: [row(id: 'f', status: OutboxStatus.rejected, otherScope: true)],
      ),
    );
    await pump(t, wrap(bloc));
    expect(find.text('Send now'), findsNothing);
  });

  testWidgets('a refused discard is shown in a snackbar (en + ar)', (t) async {
    for (final (locale, text) in [
      (const Locale('en'), 'This change is being sent right now'),
      (const Locale('ar'), 'يتم إرسال هذا التغيير الآن'),
    ]) {
      final bloc = _MockBloc();
      final loaded = PendingSyncState(
        status: PendingSyncStatus.loaded,
        rows: [row(id: 'a', status: OutboxStatus.inflight)],
      );
      final states = StreamController<PendingSyncState>();
      whenListen(bloc, states.stream, initialState: loaded);
      await pump(t, wrap(bloc, locale: locale));
      states.add(loaded.withFailure(PendingSyncFailure.discardSending, null));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.textContaining(text), findsOneWidget);
      GlobalSnackBar.dismiss();
      await states.close();
      await t.pumpWidget(const SizedBox());
    }
  });

  group('the answer at the top', () {
    Future<void> show(
      WidgetTester t,
      List<PendingSyncRow> rows, {
      Locale locale = const Locale('en'),
      List<PendingUploadRow> uploads = const [],
    }) async {
      final bloc = _MockBloc();
      whenListen(
        bloc,
        const Stream<PendingSyncState>.empty(),
        initialState: PendingSyncState(
          status: PendingSyncStatus.loaded,
          rows: rows,
          failedUploads: uploads,
        ),
      );
      await pump(t, wrap(bloc, locale: locale));
    }

    testWidgets('refused rows count first, with the way to send', (t) async {
      await show(t, [
        row(id: 'a', status: OutboxStatus.rejected),
        row(id: 'b'),
      ]);
      expect(find.text('1 needs your help'), findsOneWidget);
      expect(find.text('Needs your help'), findsOneWidget);
      expect(find.text('Waiting'), findsOneWidget);
      expect(find.text('Send now'), findsOneWidget);
    });

    testWidgets('only waiting rows: how many and that they are safe', (
      t,
    ) async {
      await show(t, [row(id: 'a'), row(id: 'b')]);
      expect(find.text('2 waiting to be sent'), findsOneWidget);
      expect(find.textContaining('safe on this phone'), findsOneWidget);
    });

    testWidgets('a row on its way says sending and offers no button', (
      t,
    ) async {
      await show(t, [row(id: 'a', status: OutboxStatus.inflight)]);
      expect(find.text('Sending…'), findsOneWidget);
      expect(find.text('Send now'), findsNothing);
    });

    testWidgets("another account's rows are not counted as mine", (t) async {
      await show(t, [row(id: 'f', otherScope: true)]);
      expect(find.text('Everything is sent'), findsOneWidget);
      expect(
        find.text('Another account still has unsent work.'),
        findsOneWidget,
      );
    });

    testWidgets('every group fits a narrow Arabic screen', (t) async {
      t.view.physicalSize = const Size(320, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await show(
        t,
        [
          row(id: 'a', status: OutboxStatus.rejected, total: '12345678.50'),
          row(id: 'b', attempts: 1),
          row(id: 'f', otherScope: true),
        ],
        locale: const Locale('ar'),
        uploads: const [
          PendingUploadRow(
            entity: 'product',
            entityId: 'p1',
            label: 'Cola',
            error: 'Image too large',
          ),
        ],
      );
      expect(find.text('صور لم تُرسل'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('fix round 1: discard of a row that was already sent once', () {
    Future<_MockBloc> open(WidgetTester t, int attempts) async {
      final bloc = _MockBloc();
      whenListen(
        bloc,
        const Stream<PendingSyncState>.empty(),
        initialState: PendingSyncState(
          status: PendingSyncStatus.loaded,
          rows: [row(id: 'a', attempts: attempts)],
        ),
      );
      await pump(t, wrap(bloc));
      await t.tap(find.text("Don't send"));
      await t.pumpAndSettle();
      return bloc;
    }

    testWidgets('attempts > 0: stronger warning and Send now', (t) async {
      final bloc = await open(t, 2);
      expect(
        find.textContaining('may already be on the server'),
        findsOneWidget,
      );
      expect(inSheet('Send now'), findsOneWidget);
      await t.tap(inSheet('Send now'));
      await t.pumpAndSettle();
      verify(() => bloc.add(const OnPendingSyncSendNow())).called(1);
      verifyNever(() => bloc.add(const OnPendingSyncDiscardRow('a')));
    });

    testWidgets('attempts > 0: Discard stays possible', (t) async {
      final bloc = await open(t, 1);
      // The sheet's destructive action (the row button is behind the sheet).
      await t.tap(find.text("Don't send").last);
      await t.pumpAndSettle();
      verify(() => bloc.add(const OnPendingSyncDiscardRow('a'))).called(1);
    });

    testWidgets('attempts == 0: normal text, no Send now', (t) async {
      await open(t, 0);
      expect(find.text("Don't send this sale?"), findsOneWidget);
      expect(
        find.textContaining(
          'The sale stays on this phone marked as not accepted',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('may already be on the server'), findsNothing);
      expect(inSheet('Send now'), findsNothing);
    });
  });
}
