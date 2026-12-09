import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/vendors_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/premium/sheets/vendors_sheet.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_theme.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _AuthState extends Mock implements AuthState {}

class _Vendors extends MockBloc<VendorsEvent, VendorsState>
    implements VendorsBloc {}

void main() {
  setUpAll(() => registerFallbackValue(const OnVendorsStarted()));

  testWidgets('a failed load shows an error with Retry, not "no vendors yet"', (
    t,
  ) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final authState = _AuthState();
    when(() => authState.permissions).thenReturn(
      const AppPermissions(
        businessType: AppBusinessType.shop,
        role: AppUserRole.manager,
      ),
    );
    final auth = _Auth();
    when(() => auth.state).thenReturn(authState);
    final vendors = _Vendors();
    const failed = VendorsState(
      status: VendorsStatus.failure,
      responseError: 'raw internal text',
    );
    when(() => vendors.state).thenReturn(failed);
    whenListen(
      vendors,
      const Stream<VendorsState>.empty(),
      initialState: failed,
    );

    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<VendorsBloc>.value(value: vendors),
        ],
        child: MaterialApp(
          theme: AppTheme.withDs(
            AppTheme.light,
            isDark: false,
            isBigFont: false,
          ),
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showVendorsSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('vendors-error')), findsOneWidget);
    expect(find.text('raw internal text'), findsNothing);
    expect(find.text('No vendors yet'), findsNothing);

    await t.tap(find.text('Retry'));
    await t.pump();
    // Opening the sheet dispatches once, Retry dispatches again.
    verify(() => vendors.add(any(that: isA<OnVendorsStarted>()))).called(2);
  });
}
