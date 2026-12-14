import 'dart:async';
import 'package:amana_pos/features/login/domain/user_error_text.dart';
import 'dart:developer';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/common/services/notifications/device_registrar.dart';
import 'package:amana_pos/common/services/notifications/fcm_token_service.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/core/sync/background/background_entry.dart';
import 'package:amana_pos/features/login/data/models/login_request.dart';
import 'package:amana_pos/features/login/data/models/login_response.dart';
import 'package:amana_pos/features/login/data/models/password_login_request.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_request.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/features/login/domain/usecase/login_usecase.dart';
import 'package:amana_pos/features/login/domain/login_country.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'login_event.dart';
part 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  static const int _otpLength = 6;

  Timer? _debounceTimer;
  Timer? _resendTimer;

  final LoginUseCase useCase;
  final CacheStorage cacheStorage;
  final FcmTokenService fcmTokenService;

  LoginBloc({
    required this.useCase,
    required this.cacheStorage,
    required this.fcmTokenService,
  }) : super(LoginState.initial()) {
    _initializeEvents();
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    _resendTimer?.cancel();
    return super.close();
  }

  void _initializeEvents() {
    on<OnMobileChangedEvent>(_onMobileChanged);
    on<OnCountryChangedEvent>(_onCountryChanged);
    on<OnLoginSubmitEvent>(_onLoginSubmit);
    on<OnPasswordLoginEvent>(_onPasswordLogin);
    on<OnChangeOtpEvent>(_onChangeOtp);
    on<OnSubmitOtpEvent>(_onSubmitOtp);
    on<OnResendOtpEvent>(_onResendOtp);
    on<OnResetEvent>(_onReset);
    on<OnOtpTimerTickEvent>(_onOtpTimerTick);
  }

  void _onMobileChanged(OnMobileChangedEvent event, Emitter<LoginState> emit) {
    final digits = event.mobile.replaceAll(RegExp(r'\D'), '');
    final expectedLength = phoneMaxLength(digits);
    final isValid = digits.length == expectedLength;

    emit(
      state.copyWith(
        phoneNumber: event.mobile,
        isMobileValid: isValid,
        isFormValid: isValid,
        clearMobileError: true,
      ),
    );
  }

  void _onCountryChanged(
    OnCountryChangedEvent event,
    Emitter<LoginState> emit,
  ) {
    emit(state.copyWith(country: event.country));
  }

  Future<void> _onLoginSubmit(
    OnLoginSubmitEvent event,
    Emitter<LoginState> emit,
  ) async {
    final digits = (state.phoneNumber ?? '').replaceAll(RegExp(r'\D'), '');

    if (digits.length < phoneMaxLength(digits)) {
      emit(
        state.copyWith(
          mobileError: LoginErrorKey.invalidPhone,
          status: PageStatus.failure,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isLoading: true,
        status: PageStatus.loading,
        clearMobileError: true,
      ),
    );

    try {
      final response = await useCase.userLogin(
        LoginRequest(phone: '${state.country.dialCode}$digits'),
      );

      if (emit.isDone) return;

      // A Left may carry a null message (expired session): still a failure.
      if (response.isLeft()) {
        emit(
          state.copyWith(
            isLoading: false,
            status: PageStatus.failure,
            responseError:
                userErrorText(response.getLeft().toNullable()) ??
                LoginErrorKey.generic,
          ),
        );
        return;
      }

      _startResendTimer();
      emit(
        state.copyWith(
          isLoading: false,
          status: PageStatus.success,
          loginStatus: LoginStatus.otp,
          otpResendSeconds: 45,
        ),
      );
    } catch (e) {
      if (emit.isDone) return;
      log('LoginBloc._onLoginSubmit error: $e');
      emit(
        state.copyWith(
          isLoading: false,
          status: PageStatus.failure,
          responseError: LoginErrorKey.generic,
        ),
      );
    }
  }

  Future<void> _onPasswordLogin(
    OnPasswordLoginEvent event,
    Emitter<LoginState> emit,
  ) async {
    final digits = (state.phoneNumber ?? '').replaceAll(RegExp(r'\D'), '');

    if (digits.length < phoneMaxLength(digits)) {
      emit(
        state.copyWith(
          mobileError: LoginErrorKey.invalidPhone,
          status: PageStatus.failure,
        ),
      );
      return;
    }

    if (event.password.isEmpty) {
      emit(
        state.copyWith(
          status: PageStatus.failure,
          responseError: LoginErrorKey.enterPassword,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isLoading: true,
        status: PageStatus.loading,
        clearMobileError: true,
      ),
    );

    try {
      final response = await useCase.passwordLogin(
        PasswordLoginRequest(
          phone: '${state.country.dialCode}$digits',
          password: event.password,
        ),
      );

      if (emit.isDone) return;

      final OtpVerifyResponse? loginResponse = response.isRight()
          ? response.getRight().toNullable()
          : null;

      if (response.isLeft()) {
        emit(
          state.copyWith(
            isLoading: false,
            status: PageStatus.failure,
            responseError:
                userErrorText(response.getLeft().toNullable()) ??
                LoginErrorKey.invalidCredentials,
          ),
        );
        return;
      }

      final authBloc = getIt<AuthBloc>();
      authBloc.add(OnLoadProfileEvent(user: loginResponse?.loginData?.user));

      await _storeTokens(
        loginResponse?.loginData?.access,
        loginResponse?.loginData?.refresh,
      );
      _registerDevice();

      if (emit.isDone) return;
      emit(
        state.copyWith(
          isLoading: false,
          status: PageStatus.success,
          loginStatus: LoginStatus.competed,
          loggedInUser: loginResponse?.loginData?.user,
        ),
      );
    } catch (e) {
      if (emit.isDone) return;
      log('LoginBloc._onPasswordLogin error: $e');
      emit(
        state.copyWith(
          isLoading: false,
          status: PageStatus.failure,
          responseError: LoginErrorKey.generic,
        ),
      );
    }
  }

  void _onChangeOtp(OnChangeOtpEvent event, Emitter<LoginState> emit) {
    emit(state.copyWith(otp: event.otpCode, clearOtpError: true));

    // Auto-submit when all digits are filled
    if (event.otpCode.length == _otpLength) {
      add(OnSubmitOtpEvent());
    }
  }

  Future<void> _onSubmitOtp(
    OnSubmitOtpEvent event,
    Emitter<LoginState> emit,
  ) async {
    final code = state.otp ?? '';
    if (code.length < _otpLength || state.isLoading || state.isPinMatched) {
      return;
    }

    emit(
      state.copyWith(
        isLoading: true,
        status: PageStatus.loading,
        clearOtpError: true,
      ),
    );

    try {
      final digits = (state.phoneNumber ?? '').replaceAll(RegExp(r'\D'), '');

      final identity = await getIt<DeviceRegistrar>().identity();

      final response = await useCase.otpVerify(
        OtpVerifyRequest(
          phone: '${state.country.dialCode}$digits',
          otp: code,
          fcmToken: await fcmTokenService.getToken(),
          platform: identity.platform,
          deviceId: identity.deviceId,
          deviceName: identity.deviceName,
          appVersion: identity.appVersion,
        ),
      );

      if (emit.isDone) return;

      final OtpVerifyResponse? loginResponse = response.isRight()
          ? response.getRight().toNullable()
          : null;

      if (response.isLeft()) {
        // The server message (wrong / expired code, inactive account...) is
        // already localised; show it as is.
        emit(
          state.copyWith(
            isLoading: false,
            status: PageStatus.failure,
            otpError:
                userErrorText(response.getLeft().toNullable()) ??
                LoginErrorKey.invalidCode,
            otp: '',
          ),
        );
        return;
      }

      final authBloc = getIt<AuthBloc>();
      authBloc.add(OnLoadProfileEvent(user: loginResponse?.loginData?.user));

      emit(
        state.copyWith(
          isLoading: false,
          status: PageStatus.success,
          isPinMatched: true,
          loggedInUser: loginResponse?.loginData?.user,
        ),
      );

      await _storeTokens(
        loginResponse?.loginData?.access,
        loginResponse?.loginData?.refresh,
      );
      _registerDevice();

      await Future.delayed(const Duration(milliseconds: 200));
      if (emit.isDone) return;

      emit(state.copyWith(loginStatus: LoginStatus.competed));
    } catch (e) {
      if (emit.isDone) return;
      emit(
        state.copyWith(
          isLoading: false,
          status: PageStatus.failure,
          otpError: LoginErrorKey.generic,
          otp: '',
        ),
      );
    }
  }

  /// Registers this device for push once tokens are stored. Deduped, never
  /// blocks or fails the login.
  void _registerDevice() {
    try {
      unawaited(getIt<DeviceRegistrar>().registerIfSignedIn(force: true));
      // Logout cancelled the OS background sync: schedule it again.
      unawaited(BackgroundSync.resume());
    } catch (_) {}
  }

  Future<void> _storeTokens(String? accessToken, String? refreshToken) async {
    await cacheStorage.save(Constants.authToken, accessToken);
    await cacheStorage.save(Constants.refreshToken, refreshToken);
  }

  Future<void> _onResendOtp(
    OnResendOtpEvent event,
    Emitter<LoginState> emit,
  ) async {
    if (state.isLoading) return;

    emit(state.copyWith(isLoading: true, clearOtpError: true));

    try {
      final response = await useCase.otpResend();

      if (emit.isDone) return;

      if (response.isLeft()) {
        emit(
          state.copyWith(
            isLoading: false,
            otpError:
                userErrorText(response.getLeft().toNullable()) ??
                LoginErrorKey.resendFailed,
          ),
        );
        return;
      }

      final resend = response.getRight().toNullable();

      _startResendTimer();
      emit(
        state.copyWith(
          isLoading: false,
          otpResendSeconds: 45,
          // Keep the latest identifier so a subsequent verify/resend stays valid.
          otpIdentifierId: resend?.otpIdentifierId ?? state.otpIdentifierId,
        ),
      );
    } catch (e) {
      if (emit.isDone) return;
      emit(state.copyWith(isLoading: false, otpError: LoginErrorKey.generic));
    }
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) add(const OnOtpTimerTickEvent());
    });
  }

  void _onOtpTimerTick(OnOtpTimerTickEvent event, Emitter<LoginState> emit) {
    if (state.otpResendSeconds <= 0) {
      _resendTimer?.cancel();
      return;
    }
    emit(state.copyWith(otpResendSeconds: state.otpResendSeconds - 1));
  }

  void _onReset(OnResetEvent event, Emitter<LoginState> emit) {
    _resendTimer?.cancel();
    if (event.isPhoneChange == true) {
      emit(
        state.copyWith(
          loginStatus: LoginStatus.form,
          status: PageStatus.initial,
          isLoading: false,
          clearOtpError: true,
          isPinMatched: false,
          otp: '',
          otpResendSeconds: 45,
        ),
      );
    } else {
      emit(LoginState.initial());
    }
  }
}
