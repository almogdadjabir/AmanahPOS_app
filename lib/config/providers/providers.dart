import 'package:amana_pos/features/settings/data/language_sync_service.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/locale_bloc/locale_bloc.dart';
import 'package:amana_pos/common/motion/device_memory_probe.dart';
import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/common/theme_bloc/theme_bloc.dart';
import 'package:amana_pos/core/offline/data/offline_local_cache.dart';
import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/business/domain/usecases/business_usecase.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/category/domain/usecases/category_usecase.dart';
import 'package:amana_pos/features/dashboard/domain/usecases/get_dashboard_summary_usecase.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/devices/domain/usecases/printer_usecase.dart';
import 'package:amana_pos/features/devices/presentation/bloc/printer_bloc.dart';
import 'package:amana_pos/features/main_screen/presentation/bloc/navigation_bloc.dart';
import 'package:amana_pos/features/notification/domain/usecase/notification_usecases.dart';
import 'package:amana_pos/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:amana_pos/features/pos/domain/sale_service.dart';
import 'package:amana_pos/features/pos/domain/usecases/pos_usecase.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/products/domain/usecases/product_usecase.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/users/domain/usecases/users_usecase.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

List<BlocProvider> getAppProviders(BuildContext context) {
  return [
    BlocProvider<AuthBloc>(create: (_) => getIt<AuthBloc>()),

    BlocProvider<ThemeBloc>(
      create: (_) => ThemeBloc(
        cacheStorage: getIt<CacheStorage>(),
        memoryProbe: const SystemMemoryProbe(),
      ),
    ),

    BlocProvider<LocaleBloc>(
      create: (_) => LocaleBloc(
        cacheStorage: getIt<CacheStorage>(),
        onLanguagePicked: getIt<LanguageSyncService>().push,
      ),
    ),

    BlocProvider<OfflineStatusBloc>(create: (_) => getIt<OfflineStatusBloc>()),

    BlocProvider<NavigationBloc>(
      create: (_) => NavigationBloc(authBloc: getIt<AuthBloc>()),
    ),

    BlocProvider<BusinessBloc>(
      create: (_) => BusinessBloc(
        useCase: getIt<BusinessUseCase>(),
        offlineLocalCache: getIt<OfflineLocalCache>(),
      ),
    ),

    BlocProvider<PosBloc>(
      create: (_) => PosBloc(
        useCase: getIt<PosUseCase>(),
        // Fix-wave I2: drop cart lines whose product was merged away,
        // discarded or deleted (at checkout and on every products change).
        unavailableProducts: (ids) =>
            getIt<SaleService>().unavailableProductIds(ids),
        changes: getIt<DbChangeNotifier>().changes,
      ),
    ),

    // Global so the POS receipt sheet and Devices settings share one
    // connection to the saved Bluetooth receipt printer.
    BlocProvider<PrinterBloc>(
      create: (_) =>
          PrinterBloc(useCase: getIt<PrinterUseCase>())
            ..add(const PrinterInitialized()),
    ),

    BlocProvider<ProductBloc>(
      create: (_) => ProductBloc(
        useCase: getIt<ProductUseCase>(),
        offlineLocalCache: getIt<OfflineLocalCache>(),
        categoryUseCase: getIt<CategoryUseCase>(),
        changes: getIt<DbChangeNotifier>().changes,
        syncNow: appSyncNow(),
      ),
    ),

    BlocProvider<DashboardSummaryBloc>(
      create: (_) => DashboardSummaryBloc(
        getDashboardSummaryUseCase: getIt<GetDashboardSummaryUseCase>(),
      ),
    ),

    // Keep global because OfflinePreparationListener + PosAppBar use it.
    BlocProvider<NotificationBloc>(
      create: (_) => NotificationBloc(
        useCases: getIt<NotificationUseCases>(),
        cacheStorage: getIt<CacheStorage>(),
      ),
    ),

    // Keep global because Business workspace reads it directly.
    BlocProvider<UserBloc>(
      create: (_) => UserBloc(
        useCase: getIt<UsersUseCase>(),
        changes: getIt<DbChangeNotifier>().changes,
      ),
    ),
  ];
}
