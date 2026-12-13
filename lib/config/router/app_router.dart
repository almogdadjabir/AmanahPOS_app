import 'package:amana_pos/features/fx_pricing/presentation/settings/fx_history_screen.dart';
import 'package:amana_pos/features/fx_pricing/presentation/settings/fx_settings_screen.dart';
import 'package:amana_pos/features/debts/presentation/debts_screen.dart';
import 'package:amana_pos/features/pairing/presentation/link_pos_screen.dart';
import 'package:amana_pos/features/pairing/presentation/tills_screen.dart';
import 'package:amana_pos/features/shifts/presentation/shifts_screen.dart';
import 'dart:io' show Platform;
import 'package:amana_pos/common/motion/motion.dart';
import 'package:amana_pos/barcode_scanner/presentation/screens/barcode_scanner_screen.dart';
import 'package:amana_pos/config/providers/feature_bloc_providers.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/business_settings_screen.dart';
import 'package:amana_pos/features/devices/presentation/printer_settings_screen.dart';
import 'package:amana_pos/features/business/presentation/shop_form_screen.dart';
import 'package:amana_pos/features/settings/presentation/profile_screen.dart';
import 'package:amana_pos/features/settings/presentation/bankak_screen.dart';
import 'package:amana_pos/features/business/presentation/shops_screen.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/features/login/presentation/login_screen.dart';
import 'package:amana_pos/features/pin/presentation/bloc/pin_bloc.dart';
import 'package:amana_pos/features/pin/presentation/pin_change_screen.dart';
import 'package:amana_pos/features/pin/presentation/pin_setup_screen.dart';
import 'package:amana_pos/features/pin/presentation/pin_unlock_screen.dart';
import 'package:amana_pos/features/main_screen/presentation/main_screen.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/product_detail_screen.dart';
import 'package:amana_pos/features/products/presentation/product_screen.dart';
import 'package:amana_pos/features/registration/presentation/registration_screen.dart';
import 'package:amana_pos/features/returns/presentation/return_items_screen.dart';
import 'package:amana_pos/features/sales_history/presentation/reports_screen.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/sales_history_screen.dart';
import 'package:amana_pos/features/category/presentation/category_screen.dart';
import 'package:amana_pos/features/customers/presentation/customers_screen.dart';
import 'package:amana_pos/features/settings/presentation/app_settings_screen.dart';
import 'package:amana_pos/features/splash/presentation/splash_screen.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_batches_screen.dart';
import 'package:amana_pos/features/notification/presentation/notifications_screen.dart';
import 'package:amana_pos/features/sync/presentation/pending_sync_screen.dart';
import 'package:amana_pos/features/sync/presentation/bloc/pending_sync_bloc.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/features/users/presentation/users_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

class AppRouter {
  static const _defaultTransitionDuration = Duration(milliseconds: 300);
  static String? currentRouteName;
  static bool enableIOSSwipeGesture = true;

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    currentRouteName = settings.name;

    switch (settings.name) {
      case RouteStrings.splash:
        return _buildRoute(
          FeatureBlocProviders.splash(child: const SplashScreen()),
          settings,
        );
      case RouteStrings.login:
        return _fadeRoute(
          FeatureBlocProviders.login(child: const LoginScreen()),
          settings,
        );
      case RouteStrings.registration:
        return _buildRoute(
          FeatureBlocProviders.registration(child: const RegistrationScreen()),
          settings,
        );
      case RouteStrings.mainScreen:
        return _fadeRoute(const MainScreen(), settings);
      case RouteStrings.businessDetailScreen:
        return _materialOrInstant(const BusinessSettingsScreen(), settings);

      case RouteStrings.shopManagementScreen:
        return _materialOrInstant(const ShopsScreen(), settings);

      case RouteStrings.shopFormScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return _materialOrInstant(
          ShopFormScreen(
            businessId: args['businessId'] as String,
            shop: args['shop'] as ShopData?,
          ),
          settings,
        );

      case RouteStrings.profileScreen:
        return _materialOrInstant(
          FeatureBlocProviders.settings(child: const ProfileScreen()),
          settings,
        );

      case RouteStrings.bankakScreen:
        return _materialOrInstant(
          FeatureBlocProviders.settings(child: const BankakScreen()),
          settings,
        );

      case RouteStrings.cashiersScreen:
        return _materialOrInstant(
          const UsersScreen(isWithAppbar: true),
          settings,
        );

      case RouteStrings.productScreen:
        return _materialOrInstant(
          const ProductsScreen(isWithAppbar: true),
          settings,
        );

      case RouteStrings.productDetailScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return _materialOrInstant(
          FeatureBlocProviders.inventory(
            child: ProductDetailScreen(product: args['product'] as ProductData),
          ),
          settings,
        );

      case RouteStrings.appSettingsScreen:
        return _materialOrInstant(
          FeatureBlocProviders.settings(child: const AppSettingsScreen()),
          settings,
        );

      case RouteStrings.fxSettingsScreen:
        return _materialOrInstant(const FxSettingsScreen(), settings);

      case RouteStrings.fxHistoryScreen:
        return _materialOrInstant(const FxHistoryScreen(), settings);

      case RouteStrings.customersScreen:
        return _buildRoute(
          FeatureBlocProviders.customers(
            child: const CustomersScreen(isWithAppbar: true),
          ),
          settings,
        );

      case RouteStrings.categoriesScreen:
        return _buildRoute(
          FeatureBlocProviders.categories(
            child: const CategoriesScreen(isWithAppbar: true),
          ),
          settings,
        );

      case RouteStrings.notificationsScreen:
        return _materialOrInstant(const NotificationsScreen(), settings);

      case RouteStrings.barcodeScannerScreen:
        // Typed so callers can `pushNamed<String>` and receive the code.
        return _materialOrInstant<String>(
          FeatureBlocProviders.barcodeScanner(
            child: const BarcodeScannerScreen(),
          ),
          settings,
        );

      case RouteStrings.expiryAlertsScreen:
        return _materialOrInstant(
          ExpiryBatchesRoute(arguments: settings.arguments),
          settings,
        );

      case RouteStrings.pendingSyncScreen:
        return _materialOrInstant(
          BlocProvider(
            create: (_) => getIt<PendingSyncBloc>(),
            child: const PendingSyncScreen(),
          ),
          settings,
        );

      case RouteStrings.debtsScreen:
        return _buildRoute(const DebtsScreen(), settings);

      case RouteStrings.tillsScreen:
        return _buildRoute(
          TillsScreen(
            businessId: settings.arguments is String
                ? settings.arguments as String
                : null,
          ),
          settings,
        );

      case RouteStrings.linkPosScreen:
        return _buildRoute(
          LinkPosScreen(
            businessId: settings.arguments is String
                ? settings.arguments as String
                : null,
          ),
          settings,
        );

      case RouteStrings.shiftsScreen:
        return _buildRoute(
          FeatureBlocProviders.shifts(child: const ShiftsScreen()),
          settings,
        );

      case RouteStrings.salesHistoryScreen:
        return _buildRoute(
          FeatureBlocProviders.salesHistory(child: const SalesHistoryScreen()),
          settings,
        );

      case RouteStrings.reportsScreen:
        return _buildRoute(
          FeatureBlocProviders.salesReports(child: const ReportsScreen()),
          settings,
        );

      case RouteStrings.printerSettingsScreen:
        return _buildRoute(const PrinterSettingsScreen(), settings);

      case RouteStrings.pinSetupScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return _fadeRoute(
          FeatureBlocProviders.pinSetup(
            user: args['user'] as User,
            tokens: args['tokens'] as EnrollTokens,
            child: const PinSetupScreen(),
          ),
          settings,
        );

      case RouteStrings.pinUnlockScreen:
        return _fadeRoute(
          FeatureBlocProviders.pinUnlock(
            child: PinUnlockScreen(
              autoBiometric:
                  (settings.arguments
                          as Map<String, dynamic>?)?['autoBiometric']
                      as bool? ??
                  true,
            ),
          ),
          settings,
        );

      case RouteStrings.pinChangeScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return _buildRoute(
          FeatureBlocProviders.pinChange(
            userId: args['userId'] as String,
            child: const PinChangeScreen(),
          ),
          settings,
        );

      case RouteStrings.returnsScreen:
        // No argument: the Returns entry, i.e. the sales list in pick mode.
        // With a sale: straight into the return flow for it.
        final sale = settings.arguments as SaleHistoryItem?;
        return _buildRoute(
          sale == null
              ? FeatureBlocProviders.salesHistory(
                  child: const SalesHistoryScreen(pickMode: true),
                )
              : ReturnItemsScreen(sale: sale),
          settings,
        );

      default:
        return _buildRoute(
          FeatureBlocProviders.splash(child: const SplashScreen()),
          settings,
        );
    }
  }

  /// Returns an instant (zero-duration, no-transition) route. Used by both
  /// [_buildRoute] when motion is off and [_materialOrInstant] for screens
  /// that previously used [MaterialPageRoute] directly.
  PageRoute<T> _instantRoute<T>(Widget child, RouteSettings settings) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          child,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    );
  }

  /// When motion is on, returns a standard [MaterialPageRoute] (vertical
  /// slide-up transition). When motion is off, returns an instant route so
  /// screens that bypassed [_buildRoute] still respect the off-switch.
  PageRoute<T> _materialOrInstant<T>(Widget child, RouteSettings settings) {
    if (!Motion.on) return _instantRoute<T>(child, settings);
    return MaterialPageRoute<T>(builder: (_) => child, settings: settings);
  }

  /// Cross-dissolve for screens that replace the whole stack (launch, sign-in,
  /// PIN, home). iOS never slides a root screen in. The duration lets the
  /// shared mark Hero finish its flight from the splash.
  PageRoute _fadeRoute(Widget child, RouteSettings settings) {
    if (!Motion.on) return _instantRoute(child, settings);
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          ),
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 250),
    );
  }

  PageRoute _buildRoute(Widget child, RouteSettings settings) {
    if (!Motion.on) {
      return _instantRoute(child, settings);
    }

    final isIOS = !kIsWeb && Platform.isIOS;

    // Only enable on iOS AND if feature flag is true
    if (isIOS && enableIOSSwipeGesture) {
      return CupertinoPageRoute(
        settings: settings,
        builder: (context) => child,
      );
    }
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1, 0);
        const end = Offset.zero;
        const curve = Curves.easeInOut;

        final tween = Tween(
          begin: begin,
          end: end,
        ).chain(CurveTween(curve: curve));
        final offsetAnimation = animation.drive(tween);

        return SlideTransition(position: offsetAnimation, child: child);
      },
      transitionDuration: _defaultTransitionDuration,
    );
  }
}

class SlidePageRoute extends PageRoute {
  final Widget child;

  SlidePageRoute({required this.child});

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    const begin = Offset(1, 0);
    const end = Offset.zero;
    const curve = Curves.easeInOut;
    final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
    final offsetAnimation = animation.drive(tween);
    return SlideTransition(position: offsetAnimation, child: child);
  }

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);
}

class FadeInRoute extends PageRoute {
  FadeInRoute({required this.child});

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  final Widget child;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return FadeTransition(opacity: animation, child: child);
  }

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);
}
