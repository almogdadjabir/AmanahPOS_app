import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/sync_pill.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Future<bool> _tapOpensPending(WidgetTester t, OfflineStatusState s) async {
  var opened = false;
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.withDs(AppTheme.light, isDark: false, isBigFont: false),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      onGenerateRoute: (settings) {
        if (settings.name == '/') {
          return MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: Center(child: SyncPill(state: s)),
            ),
          );
        }
        opened = true;
        return MaterialPageRoute<void>(builder: (_) => const SizedBox());
      },
    ),
  );
  await t.tap(find.byType(SyncPill));
  await t.pumpAndSettle();
  return opened;
}

void main() {
  testWidgets('a sync issue with nothing pending still opens the details', (
    t,
  ) async {
    final s = OfflineStatusState.initial().copyWith(
      salesSyncStatus: OfflineSalesSyncStatus.failure,
    );
    expect(s.hasFailure, isTrue);
    expect(await _tapOpensPending(t, s), isTrue);
  });

  testWidgets('all synced and nothing pending: the pill is not a link', (
    t,
  ) async {
    expect(await _tapOpensPending(t, OfflineStatusState.initial()), isFalse);
  });
}
