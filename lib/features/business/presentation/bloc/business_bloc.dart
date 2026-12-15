import 'dart:async';

import 'package:amana_pos/common/services/image/app_image_picker.dart';
import 'package:amana_pos/features/business/data/models/requests/add_business_request_dto.dart';
import 'package:amana_pos/features/receipt/data/business_logo_store.dart';
import 'package:amana_pos/common/app_progress/app_progress_cubit.dart';
import 'package:amana_pos/features/login/domain/user_error_text.dart';
import 'package:amana_pos/features/business/data/models/requests/add_shop_request_dto.dart';
import 'package:amana_pos/features/business/data/models/requests/edit_business_request_dto.dart';
import 'package:amana_pos/features/business/data/models/requests/edit_shop_request_dto.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/domain/usecases/business_usecase.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'business_event.dart';
part 'business_state.dart';

class BusinessBloc extends Bloc<BusinessEvent, BusinessState> {
  final BusinessUseCase useCase;
  final OfflineLocalCache offlineLocalCache;

  BusinessBloc({required this.useCase, required this.offlineLocalCache})
    : super(BusinessState.initial()) {
    on<OnBusinessInitial>(_init);
    on<OnEditBusiness>(_editBusiness);
    on<OnAddBusiness>(_addBusiness);
    on<OnDeactivateBusiness>(_deactivateBusiness);
    on<OnAddShop>(_addShop);
    on<OnEditShop>(_editShop);
    on<OnBusinessReset>(_reset);
  }

  Future<void> _init(
    OnBusinessInitial event,
    Emitter<BusinessState> emit,
  ) async {
    await _loadBusiness(emit);
  }

  Future<void> _loadBusiness(Emitter<BusinessState> emit) async {
    if (state.businessStatus == BusinessStatus.loading) return;

    try {
      final cachedBusinesses = await offlineLocalCache.getBusinesses();

      if (emit.isDone) return;

      if (cachedBusinesses.isNotEmpty) {
        emit(
          state.copyWith(
            isLoading: false,
            businessStatus: BusinessStatus.success,
            businessList: cachedBusinesses,
            clearResponseError: true,
          ),
        );

        // AuthBloc owns the businesses network fetch on every login and saves
        // to SQLite cache immediately before this code ever runs.  A second
        // independent call from BusinessBloc would duplicate that request with
        // no additional benefit — the cache is already fresh.
        return;
      }

      // Cache is empty (e.g. very first launch, or after clearAllOnLogout for a
      // different-user login).  Fetch from the network and populate the cache.
      emit(
        state.copyWith(
          isLoading: true,
          businessStatus: BusinessStatus.loading,
          clearResponseError: true,
        ),
      );

      final response = await getIt<AppProgressCubit>().run(
        () => useCase.getBusinessList(),
      );

      if (emit.isDone) return;

      final error = response.getLeft().toNullable();
      final business = response.getRight().toNullable();

      // `Left(null)` is how an expired session / failed refresh is reported:
      // it is a FAILURE, not "this user has no businesses" (which would show
      // the add-business screen and cache an empty list).
      if (response.isLeft()) {
        emit(
          state.copyWith(
            isLoading: false,
            responseError: userErrorText(error),
            businessStatus: BusinessStatus.failure,
          ),
        );
        return;
      }

      final freshBusinesses = business?.data ?? [];

      await offlineLocalCache.saveBusinessesToCache(freshBusinesses);

      if (emit.isDone) return;

      final normalizedBusinesses = await offlineLocalCache.getBusinesses();

      if (emit.isDone) return;

      emit(
        state.copyWith(
          isLoading: false,
          businessList: normalizedBusinesses,
          businessStatus: BusinessStatus.success,
          clearResponseError: true,
        ),
      );
    } catch (e) {
      if (emit.isDone) return;

      emit(
        state.copyWith(
          isLoading: false,
          businessStatus: BusinessStatus.failure,
        ),
      );
    }
  }

  Future<void> _addBusiness(
    OnAddBusiness event,
    Emitter<BusinessState> emit,
  ) async {
    if (state.submitStatus == BusinessSubmitStatus.loading) {
      return;
    }

    emit(
      state.copyWith(
        submitStatus: BusinessSubmitStatus.loading,
        clearSubmitError: true,
      ),
    );

    try {
      final payload = AddBusinessRequestDto(
        name: event.name,
        address: event.address,
        phone: event.phone,
        email: event.email,
      );
      final response = await useCase.addBusiness(payload);

      response.fold(
        (error) => emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.failure,
            submitError: userErrorText(error),
          ),
        ),
        (newBusiness) => emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.success,
            businessList: [...?state.businessList, newBusiness.data!],
          ),
        ),
      );
    } catch (e) {
      emit(state.copyWith(submitStatus: BusinessSubmitStatus.failure));
    }
  }

  Future<void> _deactivateBusiness(
    OnDeactivateBusiness event,
    Emitter<BusinessState> emit,
  ) async {
    emit(
      state.copyWith(
        submitStatus: BusinessSubmitStatus.loading,
        clearSubmitError: true,
      ),
    );

    try {
      final response = await useCase.deactivateBusiness(event.businessId);

      response.fold(
        (error) => emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.failure,
            submitError: userErrorText(error),
          ),
        ),
        (_) => emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.success,
            businessList: state.businessList?.map((b) {
              if (b.id != event.businessId) return b;
              return BusinessData(
                id: b.id,
                name: b.name,
                address: b.address,
                phone: b.phone,
                email: b.email,
                slug: b.slug,
                businessType: b.businessType,
                owner: b.owner,
                logo: b.logo,
                taxEnabled: b.taxEnabled,
                taxName: b.taxName,
                taxRate: b.taxRate,
                taxInclusive: b.taxInclusive,
                activeSubscription: b.activeSubscription,
                isActive: false,
                shopCount: b.shopCount,
                counts: b.counts,
                shops: b.shops,
                createdAt: b.createdAt,
                updatedAt: b.updatedAt,
              );
            }).toList(),
          ),
        ),
      );
    } catch (e) {
      emit(state.copyWith(submitStatus: BusinessSubmitStatus.failure));
    }
  }

  Future<void> _editBusiness(
    OnEditBusiness event,
    Emitter<BusinessState> emit,
  ) async {
    emit(
      state.copyWith(
        submitStatus: BusinessSubmitStatus.loading,
        clearSubmitError: true,
      ),
    );

    try {
      final response = await useCase.editBusiness(
        event.businessId,
        EditBusinessRequestDto(
          name: event.name,
          address: event.address,
          phone: event.phone,
          email: event.email,
          taxEnabled: event.taxEnabled,
          taxName: event.taxName,
          taxRate: event.taxRate,
          taxInclusive: event.taxInclusive,
          logo: event.logo,
        ),
      );

      if (response.isLeft()) {
        emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.failure,
            submitError: userErrorText(response.getLeft().toNullable()),
          ),
        );
        return;
      }

      // A new logo gets its address from the server: read the list again, so
      // this screen, the receipt and the cache all see the new picture.
      List<BusinessData>? fresh;
      if (event.logo != null) {
        fresh = await _freshBusinessList();
        if (emit.isDone) return;
      }

      final updated =
          fresh ??
          state.businessList?.map((b) {
            if (b.id != event.businessId) return b;
            return BusinessData(
              id: b.id,
              name: event.name,
              address: event.address,
              phone: event.phone,
              email: event.email,
              slug: b.slug,
              businessType: b.businessType,
              owner: b.owner,
              logo: b.logo,
              taxEnabled: event.taxEnabled ?? b.taxEnabled,
              taxName: event.taxName ?? b.taxName,
              taxRate: event.taxRate?.toString() ?? b.taxRate,
              taxInclusive: event.taxInclusive ?? b.taxInclusive,
              activeSubscription: b.activeSubscription,
              isActive: b.isActive,
              shopCount: b.shopCount,
              counts: b.counts,
              shops: b.shops,
              createdAt: b.createdAt,
              updatedAt: b.updatedAt,
            );
          }).toList();

      // A restart reads the business from the cache: an edit that only
      // reached the in-memory list would show the old name again.
      if (fresh == null && updated != null) {
        try {
          await offlineLocalCache.saveBusinessesToCache(updated);
        } catch (_) {}
        if (emit.isDone) return;
      }

      emit(
        state.copyWith(
          submitStatus: BusinessSubmitStatus.success,
          businessList: updated,
        ),
      );
    } catch (e) {
      emit(state.copyWith(submitStatus: BusinessSubmitStatus.failure));
    }
  }

  /// The business list from the server, saved to the local cache. Null when
  /// it cannot be read (offline): the caller keeps what it has. Also keeps the
  /// logo picture on this phone so a receipt printed offline still has it.
  Future<List<BusinessData>?> _freshBusinessList() async {
    try {
      final response = await useCase.getBusinessList();
      final list = response.getRight().toNullable()?.data;
      if (list == null || list.isEmpty) return null;
      await offlineLocalCache.saveBusinessesToCache(list);
      final saved = await offlineLocalCache.getBusinesses();
      unawaited(BusinessLogoStore().prefetch(saved.first.logo));
      return saved;
    } catch (_) {
      return null;
    }
  }

  Future<void> _addShop(OnAddShop event, Emitter<BusinessState> emit) async {
    emit(
      state.copyWith(
        submitStatus: BusinessSubmitStatus.loading,
        clearSubmitError: true,
      ),
    );

    try {
      final response = await useCase.addShop(
        event.businessId,
        AddShopRequestDto(
          name: event.name,
          address: event.address,
          phone: event.phone,
        ),
      );

      response.fold(
        (error) => emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.failure,
            submitError: userErrorText(error),
          ),
        ),
        (newShop) => emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.success,
            businessList: state.businessList?.map((b) {
              if (b.id != event.businessId) return b;
              return BusinessData(
                id: b.id,
                name: b.name,
                slug: b.slug,
                owner: b.owner,
                logo: b.logo,
                address: b.address,
                phone: b.phone,
                email: b.email,
                isActive: b.isActive,
                shopCount: (b.shopCount ?? 0) + 1,
                shops: [...?b.shops, newShop.data!],
                createdAt: b.createdAt,
                updatedAt: b.updatedAt,
              );
            }).toList(),
          ),
        ),
      );
    } catch (e) {
      emit(state.copyWith(submitStatus: BusinessSubmitStatus.failure));
    }
  }

  Future<void> _reset(
    OnBusinessReset event,
    Emitter<BusinessState> emit,
  ) async {
    emit(BusinessState.initial());
    if (event.reload) add(const OnBusinessInitial());
  }

  Future<void> _editShop(OnEditShop event, Emitter<BusinessState> emit) async {
    emit(
      state.copyWith(
        submitStatus: BusinessSubmitStatus.loading,
        clearSubmitError: true,
      ),
    );

    try {
      final response = await useCase.editShop(
        event.businessId,
        event.shopId,
        EditShopRequestDto(
          name: event.name,
          address: event.address,
          phone: event.phone,
          isActive: event.isActive,
        ),
      );

      response.fold(
        (error) => emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.failure,
            submitError: userErrorText(error),
          ),
        ),
        (_) => emit(
          state.copyWith(
            submitStatus: BusinessSubmitStatus.success,
            businessList: state.businessList?.map((b) {
              if (b.id != event.businessId) return b;
              return BusinessData(
                id: b.id,
                name: b.name,
                slug: b.slug,
                businessType: b.businessType,
                owner: b.owner,
                logo: b.logo,
                address: b.address,
                phone: b.phone,
                email: b.email,
                taxEnabled: b.taxEnabled,
                taxName: b.taxName,
                taxRate: b.taxRate,
                taxInclusive: b.taxInclusive,
                activeSubscription: b.activeSubscription,
                counts: b.counts,
                isActive: b.isActive,
                shopCount: b.shopCount,
                createdAt: b.createdAt,
                updatedAt: b.updatedAt,
                shops: b.shops?.map((s) {
                  if (s.id != event.shopId) return s;
                  return ShopData(
                    id: s.id,
                    business: s.business,
                    name: event.name,
                    address: event.address,
                    phone: event.phone,
                    isActive: event.isActive ?? s.isActive,
                    createdAt: s.createdAt,
                    updatedAt: s.updatedAt,
                  );
                }).toList(),
              );
            }).toList(),
          ),
        ),
      );
    } catch (e) {
      emit(state.copyWith(submitStatus: BusinessSubmitStatus.failure));
    }
  }
}
