import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/main_screen/presentation/offline_preparation_listener.dart';
import 'package:amana_pos/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Product extends MockBloc<ProductEvent, ProductState>
    implements ProductBloc {}

class _Business extends MockBloc<BusinessEvent, BusinessState>
    implements BusinessBloc {}

class _Notif extends MockBloc<NotificationEvent, NotificationState>
    implements NotificationBloc {}

class _Pos extends MockBloc<PosEvent, PosState> implements PosBloc {}

class _Dash extends MockBloc<DashboardSummaryEvent, DashboardSummaryState>
    implements DashboardSummaryBloc {}

class _Auth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  setUpAll(() {
    registerFallbackValue(const OnProductReset());
    registerFallbackValue(const OnBusinessReset());
    registerFallbackValue(const OnNotificationReset());
    registerFallbackValue(const PosSessionReset());
    registerFallbackValue(const OnDashboardSummaryReset());
  });

  testWidgets(
    'an account switch resets the app-wide blocs and reloads the badge, '
    'although the screen-scoped blocs (category, inventory…) are not provided',
    (tester) async {
      final product = _Product();
      final business = _Business();
      final notif = _Notif();
      final pos = _Pos();
      final dash = _Dash();
      late BuildContext inner;
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ProductBloc>.value(value: product),
            BlocProvider<BusinessBloc>.value(value: business),
            BlocProvider<NotificationBloc>.value(value: notif),
            BlocProvider<PosBloc>.value(value: pos),
            BlocProvider<DashboardSummaryBloc>.value(value: dash),
          ],
          child: Builder(
            builder: (c) {
              inner = c;
              return const SizedBox();
            },
          ),
        ),
      );

      resetSessionBlocs(inner);

      verify(() => product.add(const OnProductReset())).called(1);
      verify(() => business.add(const OnBusinessReset())).called(1);
      verifyInOrder([
        () => notif.add(const OnNotificationReset()),
        () => notif.add(const OnLoadUnreadCount()),
      ]);
      verify(() => pos.add(const PosSessionReset())).called(1);
      verify(() => dash.add(const OnDashboardSummaryReset())).called(1);
    },
  );

  testWidgets('one missing provider never skips the resets after it', (
    tester,
  ) async {
    final notif = _Notif();
    late BuildContext inner;
    await tester.pumpWidget(
      BlocProvider<NotificationBloc>.value(
        value: notif,
        child: Builder(
          builder: (c) {
            inner = c;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(() => resetSessionBlocs(inner), returnsNormally);
    verify(() => notif.add(const OnLoadUnreadCount())).called(1);
  });

  testWidgets('a sign-out resets the blocs but calls no API', (tester) async {
    final business = _Business();
    final notif = _Notif();
    final auth = _Auth();
    when(() => auth.state).thenReturn(AuthState.initial());
    late BuildContext inner;
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<BusinessBloc>.value(value: business),
          BlocProvider<NotificationBloc>.value(value: notif),
        ],
        child: Builder(
          builder: (c) {
            inner = c;
            return const SizedBox();
          },
        ),
      ),
    );

    resetSessionBlocs(inner);

    verify(() => business.add(const OnBusinessReset(reload: false))).called(1);
    verify(() => notif.add(const OnNotificationReset())).called(1);
    verifyNever(() => notif.add(const OnLoadUnreadCount()));
  });
}
