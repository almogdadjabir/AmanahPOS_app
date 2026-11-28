import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/common/services/notifications/fcm_token_service.dart';
import 'package:amana_pos/features/login/data/models/login_request.dart';
import 'package:amana_pos/features/login/data/models/password_login_request.dart';
import 'package:amana_pos/features/login/domain/usecase/login_usecase.dart';
import 'package:amana_pos/features/login/domain/user_error_text.dart';
import 'package:amana_pos/features/login/presentation/bloc/login_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockUseCase extends Mock implements LoginUseCase {}

class _MockCache extends Mock implements CacheStorage {}

class _MockFcm extends Mock implements FcmTokenService {}

void main() {
  late _MockUseCase useCase;

  setUpAll(() {
    registerFallbackValue(LoginRequest());
    registerFallbackValue(PasswordLoginRequest());
  });

  setUp(() => useCase = _MockUseCase());

  LoginBloc build() => LoginBloc(
    useCase: useCase,
    cacheStorage: _MockCache(),
    fcmTokenService: _MockFcm(),
  );

  LoginState seeded() => LoginState.initial().copyWith(
    phoneNumber: '912345678',
    isMobileValid: true,
    isFormValid: true,
  );

  blocTest<LoginBloc, LoginState>(
    'send code: the server message is shown without its support line',
    build: () {
      when(() => useCase.userLogin(any())).thenAnswer(
        (_) async =>
            const Left('Account is inactive.\n(ACCOUNT_INACTIVE · req_1)'),
      );
      return build();
    },
    seed: seeded,
    act: (b) => b.add(OnLoginSubmitEvent()),
    verify: (b) {
      expect(b.state.status, PageStatus.failure);
      expect(b.state.responseError, 'Account is inactive.');
      expect(b.state.loginStatus, LoginStatus.form);
      expect(b.state.isLoading, isFalse);
    },
  );

  blocTest<LoginBloc, LoginState>(
    'send code: a Left with no message is a failure, not the code step',
    build: () {
      when(
        () => useCase.userLogin(any()),
      ).thenAnswer((_) async => const Left(null));
      return build();
    },
    seed: seeded,
    act: (b) => b.add(OnLoginSubmitEvent()),
    verify: (b) {
      expect(b.state.loginStatus, LoginStatus.form);
      expect(b.state.status, PageStatus.failure);
      expect(b.state.responseError, LoginErrorKey.generic);
    },
  );

  blocTest<LoginBloc, LoginState>(
    'password login: empty failure maps to the credentials marker',
    build: () {
      when(
        () => useCase.passwordLogin(any()),
      ).thenAnswer((_) async => const Left(''));
      return build();
    },
    seed: seeded,
    act: (b) => b.add(const OnPasswordLoginEvent(password: 'x')),
    verify: (b) {
      expect(b.state.responseError, LoginErrorKey.invalidCredentials);
      expect(b.state.loginStatus, LoginStatus.form);
    },
  );

  blocTest<LoginBloc, LoginState>(
    'resend code: the server message is shown clean, marker when empty',
    build: () {
      when(() => useCase.otpResend()).thenAnswer(
        (_) async => const Left('Wait before asking again.\n(OTP_COOLDOWN)'),
      );
      return build();
    },
    seed: seeded,
    act: (b) => b.add(const OnResendOtpEvent()),
    verify: (b) {
      expect(b.state.otpError, 'Wait before asking again.');
      expect(b.state.isLoading, isFalse);
    },
  );

  blocTest<LoginBloc, LoginState>(
    'unexpected exception never leaks its text',
    build: () {
      when(
        () => useCase.userLogin(any()),
      ).thenThrow(StateError('Bad state: secret internals'));
      return build();
    },
    seed: seeded,
    act: (b) => b.add(OnLoginSubmitEvent()),
    verify: (b) {
      expect(b.state.responseError, LoginErrorKey.generic);
    },
  );
}
