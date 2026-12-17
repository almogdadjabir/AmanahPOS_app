import 'dart:async';

import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/features/main_screen/data/app_feature.dart';
import 'package:amana_pos/features/main_screen/presentation/bloc/navigation_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockAuth extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

AuthState _session(String role, int sessionId) => AuthState(
  isLoggedIn: true,
  sessionId: sessionId,
  profile: User(id: 'u$sessionId', role: role),
  defaultBusiness: BusinessData(id: 'b', businessType: 'shop'),
);

void main() {
  late StreamController<AuthState> auth;
  late NavigationBloc nav;

  setUp(() {
    auth = StreamController<AuthState>.broadcast();
    final bloc = _MockAuth();
    whenListen(bloc, auth.stream, initialState: AuthState.initial());
    nav = NavigationBloc(authBloc: bloc);
  });

  tearDown(() async {
    await nav.close();
    await auth.close();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('owner lands on Home, cashier on Sell', () async {
    auth.add(_session('owner', 1));
    await settle();
    expect(nav.state.currentFeature, AppFeature.business);

    auth.add(AuthState.initial()); // sign out
    await settle();
    auth.add(_session('cashier', 2));
    await settle();
    expect(nav.state.currentFeature, AppFeature.pos);
  });

  test('switching account without a sign-out lands again, per role', () async {
    auth.add(_session('owner', 1));
    await settle();
    expect(nav.state.currentFeature, AppFeature.business);

    nav.add(const NavigationFeatureSelected(AppFeature.pos));
    await settle();
    expect(nav.state.currentFeature, AppFeature.pos);

    // A second owner takes over the session: starts on Home again.
    auth.add(_session('owner', 2));
    await settle();
    expect(nav.state.currentFeature, AppFeature.business);

    // Then a cashier: never inherits the owner's tab.
    auth.add(_session('cashier', 3));
    await settle();
    expect(nav.state.currentFeature, AppFeature.pos);
  });
}
