import 'dart:async';

import 'package:amana_pos/common/services/device/device_logout_service.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/domain/usecases/business_usecase.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/features/login/domain/usecase/login_usecase.dart';
import 'package:amana_pos/features/pin/data/biometric_unlock_service.dart';
import 'package:amana_pos/features/pin/data/pin_vault_service.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_bloc/flutter_bloc.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase useCase;
  final BusinessUseCase businessUseCase;
  final OfflineLocalCache offlineLocalCache;
  final OfflineStatusBloc offlineStatusBloc;

  String? _currentUserXTenantID;
  String? _currentBusinessId;
  bool _loggedOut = false;
  DateTime? _lastBusinessFetchAt;

  /// The business whose rows sit in the offline database, kept on disk. The
  /// in-memory ids above die with the process: a sign-out that ended without
  /// the wipe (session revoked, app killed mid-logout) followed by a restart
  /// would let another business sign in on top of the old catalog.
  static const String _dataOwnerKey = 'offline_data_owner_business';

  /// Wipes the offline catalog when [incomingBusiness] is not the one that
  /// owns it, then records [incomingBusiness] as the owner.
  Future<void> _claimOfflineData(
    String? incomingBusiness, {
    required bool wipe,
  }) async {
    try {
      final owner = await useCase.cacheStorage.getValue(_dataOwnerKey);
      final foreign =
          owner != null &&
          owner.isNotEmpty &&
          incomingBusiness != null &&
          owner != incomingBusiness;
      if (wipe || foreign) await offlineLocalCache.clearAllOnLogout();
      if (incomingBusiness != null && incomingBusiness.isNotEmpty) {
        await useCase.cacheStorage.save(_dataOwnerKey, incomingBusiness);
      }
    } catch (_) {
      if (wipe) await offlineLocalCache.clearAllOnLogout();
    }
  }

  /// Strings for messages this bloc builds itself (no BuildContext here).
  final AppLocalizations Function() _tr;

  AuthBloc({
    required this.useCase,
    required this.businessUseCase,
    required this.offlineLocalCache,
    required this.offlineStatusBloc,
    AppLocalizations Function()? localizations,
  }) : _tr = localizations ?? _appLocalizations,
       super(AuthState.initial()) {
    on<OnLoadProfileEvent>(_onLoadProfile);
    on<OnLoadBusinessEvent>(_onLoadBusinessEvent);
    on<OnProfileUpdated>(_onProfileUpdated);
    on<OnLogoutEvent>(_onLogout);
  }

  /// The app's current locale (via the root navigator), English when no
  /// widget tree is mounted (tests, early start).
  static AppLocalizations _appLocalizations() {
    try {
      final ctx = Constants.navigatorKey.currentContext;
      final tr = ctx == null ? null : AppLocalizations.of(ctx);
      if (tr != null) return tr;
    } catch (_) {
      // No binding (headless / tests): fall back to English.
    }
    return lookupAppLocalizations(const Locale('en'));
  }

  Future<void> _onLoadProfile(
    OnLoadProfileEvent event,
    Emitter<AuthState> emit,
  ) async {
    try {
      if (event.user != null) {
        final incomingId = _userIdFrom(event.user!);
        final incomingBusiness = event.user!.businessId;

        final isDifferentUser =
            _loggedOut ||
            (_currentUserXTenantID != null &&
                _currentUserXTenantID != incomingId);
        final isDifferentBusiness =
            _loggedOut ||
            (_currentBusinessId != null &&
                _currentBusinessId != incomingBusiness);
        _loggedOut = false;

        // Only wipe the offline catalog when the business actually changes.
        // Cashiers of the same business switching via PIN keep the cache.
        await _claimOfflineData(incomingBusiness, wipe: isDifferentBusiness);

        _currentUserXTenantID = incomingId;
        _currentBusinessId = incomingBusiness;
        _emitProfileLoaded(emit, event.user!, userSwitched: isDifferentUser);
        add(OnLoadBusinessEvent());
        return;
      }

      if (state.authStatus == AuthStatus.loading) return;

      final token = await useCase.cacheStorage.read(Constants.authToken);
      if (token == null || token.isEmpty) return;

      emit(
        state.copyWith(const AuthStateUpdate(authStatus: AuthStatus.loading)),
      );

      final cached = await useCase.cacheStorage.getTypedObject<User>(
        Constants.cachedProfile,
        (json) => User.fromJson(json),
      );

      if (cached != null) {
        final cachedId = _userIdFrom(cached);
        if (_currentUserXTenantID != null &&
            _currentUserXTenantID != cachedId) {
          await useCase.cacheStorage.save(Constants.cachedProfile, null);
        } else {
          _currentUserXTenantID = cachedId;
          _emitProfileLoaded(emit, cached, userSwitched: false);
          add(OnLoadBusinessEvent());
        }
      }

      final result = await useCase.getProfile();
      final fresh = result.getRight().toNullable();
      final error = result.getLeft().toNullable();

      if (fresh != null) {
        final incomingId = _userIdFrom(fresh.user!);
        final incomingBusiness = fresh.user!.businessId;

        final isDifferentUser =
            _loggedOut ||
            (_currentUserXTenantID != null &&
                _currentUserXTenantID != incomingId);
        final isDifferentBusiness =
            _loggedOut ||
            (_currentBusinessId != null &&
                _currentBusinessId != incomingBusiness);
        _loggedOut = false;

        // Wipe the DB so the old business's data is gone before the new
        // session starts. Same-business user switches keep the cache.
        await _claimOfflineData(incomingBusiness, wipe: isDifferentBusiness);

        _currentUserXTenantID = incomingId;
        _currentBusinessId = incomingBusiness;
        await useCase.cacheStorage.saveObject(
          Constants.cachedProfile,
          fresh.user!.toJson(),
        );

        // Only bump sessionId when a different user logs in.
        // Same user re-logging in must NOT trigger bloc resets.
        _emitProfileLoaded(emit, fresh.user!, userSwitched: isDifferentUser);
      } else {
        if (cached == null) _emitFailure(emit, error);
      }

      add(OnLoadBusinessEvent());
    } catch (e) {
      // Never surface the exception text (stack/type names) to the user.
      if (state.profile == null) _emitFailure(emit, _tr().somethingWentWrong);
    }
  }

  Future<void> _onLogout(OnLogoutEvent event, Emitter<AuthState> emit) async {
    try {
      if (state.authStatus == AuthStatus.loading) return;

      emit(
        state.copyWith(const AuthStateUpdate(authStatus: AuthStatus.loading)),
      );

      // The first-setup screen's local-only sign-out skips the network
      // requirement; the unsynced-outbox gate below still applies.
      final isOnline =
          event.localOnly || await offlineStatusBloc.isDeviceOnline;
      if (!isOnline) {
        emit(
          state.copyWith(
            AuthStateUpdate(
              authStatus: AuthStatus.failure,
              responseError: _tr().authLogoutOffline,
            ),
          ),
        );
        return;
      }

      final blockingCount =
          await offlineStatusBloc.blockingPendingOfflineSalesCount;
      if (blockingCount > 0) {
        emit(
          state.copyWith(
            AuthStateUpdate(
              authStatus: AuthStatus.failure,
              // Rows may be stock / inbound too, not only sales.
              responseError: _tr().authLogoutUnsynced(blockingCount),
            ),
          ),
        );
        return;
      }

      // Stop sync of this scope first: no bootstrap/pull page may land
      // after the wipe (ledger T7 M2).
      // Server logout (refresh token, push tokens, device list), delete the
      // Firebase token, forget the registrations, cancel background sync.
      // Best effort with a short timeout: never blocks sign-out. The device
      // id is kept (it belongs to the phone).
      await getIt<DeviceLogoutService>().signOut(
        refreshToken: await useCase.cacheStorage.getValue(
          Constants.refreshToken,
        ),
      );
      await DependenciesProvider.pauseSyncForWipe();
      await offlineLocalCache.clearAllOnLogout();
      await useCase.cacheStorage.save(_dataOwnerKey, null);
      await useCase.cacheStorage.save(Constants.xTenantID, null);
      await useCase.cacheStorage.save(Constants.authToken, null);
      await useCase.cacheStorage.save(Constants.refreshToken, null);
      await useCase.cacheStorage.save(Constants.cachedProfile, null);

      try {
        await useCase.cacheStorage.clearOnLogout();
      } catch (_) {}

      // Signing out removes everyone's PIN enrolment and the Face ID choice,
      // so the next launch starts at sign-in. Locking is the separate action.
      await getIt<PinVaultService>().clearVault();
      await getIt<BiometricUnlockService>().disable();

      _currentUserXTenantID = null;
      _currentBusinessId = null;
      _loggedOut = true;
      _lastBusinessFetchAt = null;

      offlineStatusBloc.add(const OnOfflineStatusResetRequested());

      emit(AuthState.initial());
      _navigateToWelcome();
    } catch (e) {
      // Still signed in: restart sync if it was paused for the wipe.
      unawaited(DependenciesProvider.resumeSyncAfterFailedWipe());
      emit(
        state.copyWith(
          AuthStateUpdate(
            authStatus: AuthStatus.failure,
            responseError: _tr().authLogoutFailed,
          ),
        ),
      );
    }
  }

  Future<void> _onLoadBusinessEvent(
    OnLoadBusinessEvent event,
    Emitter<AuthState> emit,
  ) async {
    if (state.businessStatus == BusinessStatus.loading) return;

    emit(
      state.copyWith(
        const AuthStateUpdate(businessStatus: BusinessStatus.loading),
      ),
    );

    BusinessData? cachedBusiness;

    try {
      final cachedBusinesses = await offlineLocalCache.getBusinesses();
      if (cachedBusinesses.isNotEmpty) {
        cachedBusiness = cachedBusinesses.first;
        await useCase.cacheStorage.save(Constants.xTenantID, cachedBusiness.id);
        if (!emit.isDone) {
          emit(
            state.copyWith(
              AuthStateUpdate(
                defaultBusiness: cachedBusiness,
                businessStatus: BusinessStatus.success,
              ),
            ),
          );
        }
        offlineStatusBloc.add(const OnOfflineStatusStarted());
        return;
      }
    } catch (_) {}

    // Debounce the network call — two rapid dispatches of OnLoadBusinessEvent
    // (once on cached profile, once on fresh profile) would otherwise hit the
    // businesses endpoint twice within the same login flow.
    final now = DateTime.now();
    if (_lastBusinessFetchAt != null &&
        now.difference(_lastBusinessFetchAt!) < const Duration(seconds: 30)) {
      return;
    }
    _lastBusinessFetchAt = now;

    try {
      final response = await businessUseCase.getBusinessList();
      final business = response.getRight().toNullable();

      // Left(null) = expired session / failed refresh: a failure, never an
      // empty business list (that routes the user to "add business").
      if (response.isLeft()) {
        if (cachedBusiness != null) {
          if (!emit.isDone) {
            emit(
              state.copyWith(
                AuthStateUpdate(
                  defaultBusiness: cachedBusiness,
                  businessStatus: BusinessStatus.success,
                ),
              ),
            );
          }
          return;
        }
        if (!emit.isDone) {
          emit(
            state.copyWith(
              const AuthStateUpdate(businessStatus: BusinessStatus.failure),
            ),
          );
        }
        offlineStatusBloc.add(const OnOfflineStatusStarted());
        return;
      }

      final businessList = business?.data ?? [];
      if (businessList.isEmpty) {
        if (!emit.isDone) {
          emit(
            state.copyWith(
              const AuthStateUpdate(businessStatus: BusinessStatus.success),
            ),
          );
        }
        return;
      }

      final defaultBusiness = businessList.first;
      await useCase.cacheStorage.save(Constants.xTenantID, defaultBusiness.id);

      if (!emit.isDone) {
        emit(
          state.copyWith(
            AuthStateUpdate(
              defaultBusiness: defaultBusiness,
              businessStatus: BusinessStatus.success,
            ),
          ),
        );
      }

      offlineStatusBloc.add(const OnOfflineStatusStarted());
    } catch (e) {
      if (cachedBusiness != null) {
        if (!emit.isDone) {
          emit(
            state.copyWith(
              AuthStateUpdate(
                defaultBusiness: cachedBusiness,
                businessStatus: BusinessStatus.success,
              ),
            ),
          );
        }
        offlineStatusBloc.add(const OnOfflineStatusStarted());
        return;
      }
      if (!emit.isDone) {
        emit(
          state.copyWith(
            const AuthStateUpdate(businessStatus: BusinessStatus.failure),
          ),
        );
      }
      offlineStatusBloc.add(const OnOfflineStatusStarted());
    }
  }

  String? _userIdFrom(User u) => u.id;

  void _navigateToWelcome() {
    Constants.navigatorKey.currentState?.pushNamedAndRemoveUntil(
      RouteStrings.splash,
      (_) => false,
    );
  }

  /// [userSwitched] = true only when a confirmed DIFFERENT user is logging in.
  /// This is the only time we bump sessionId, which triggers data bloc resets.
  void _emitProfileLoaded(
    Emitter<AuthState> emit,
    User p, {
    required bool userSwitched,
  }) {
    emit(
      state.copyWith(
        AuthStateUpdate(
          profile: p,
          isLoggedIn: true,
          authStatus: AuthStatus.success,
          sessionId: userSwitched ? state.sessionId + 1 : state.sessionId,
        ),
      ),
    );
  }

  void _emitFailure(Emitter<AuthState> emit, String? error) {
    emit(
      state.copyWith(
        AuthStateUpdate(authStatus: AuthStatus.failure, responseError: error),
      ),
    );
  }

  void _onProfileUpdated(OnProfileUpdated event, Emitter<AuthState> emit) {
    // Targeted in-place profile update.
    // Does not reload business, does not bump sessionId.
    emit(state.copyWith(AuthStateUpdate(profile: event.user)));
  }

  @override
  Future<void> close() {
    _loggedOut = false;
    _currentUserXTenantID = null;
    _currentBusinessId = null;
    return super.close();
  }
}
