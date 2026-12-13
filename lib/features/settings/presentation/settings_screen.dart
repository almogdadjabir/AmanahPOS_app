import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/fx_pricing/presentation/settings/fx_settings_format.dart';
import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/core/offline/presentation/bloc/offline_status_bloc.dart';
import 'package:amana_pos/core/permissions/app_permissions.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/business/presentation/widgets/business_brand.dart';
import 'package:amana_pos/features/devices/presentation/bloc/printer_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_report_screen.dart';
import 'package:amana_pos/features/login/data/models/otp_verify_response.dart';
import 'package:amana_pos/features/pin/data/pin_vault_service.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/settings/presentation/widgets/account_card.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_actions.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/features/stockcount/presentation/stock_count_screen.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The More screen: you, what you manage, your business, this device,
/// preferences, security and sign out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (p, c) =>
          p.profile != c.profile ||
          p.authStatus != c.authStatus ||
          p.defaultBusiness != c.defaultBusiness,
      builder: (context, authState) {
        final profile = authState.profile;

        // Only before the profile exists: a refresh or a sign-out in progress
        // must not blank the tab.
        if (profile == null) {
          return DsPage.tab(
            title: context.tr.mrTitle,
            bodyBuilder: (context, controller) =>
                const Center(child: DsSpinner()),
          );
        }

        return _MoreScreen(
          profile: profile,
          permissions: authState.permissions,
        );
      },
    );
  }
}

class _MoreScreen extends StatefulWidget {
  final User profile;
  final AppPermissions permissions;

  const _MoreScreen({required this.profile, required this.permissions});

  @override
  State<_MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<_MoreScreen> {
  bool _pinEnrolled = false;
  bool _shiftsOn = false;
  bool _accountOn = false;
  bool _countOn = false;
  bool _fxHistoryOn = false;
  StreamSubscription<BusinessFeatures>? _featuresSub;
  StreamSubscription<bool>? _fxSub;

  String? get _userId => widget.profile.id;

  @override
  void initState() {
    super.initState();
    // Read the saved list again: a logo changed elsewhere arrives with the sync.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BusinessBloc>().add(const OnBusinessInitial());
    });
    _loadPin();
    if (widget.permissions.isManager) {
      _fxSub = getIt<DbChangeNotifier>()
          .watch<bool>(
            tables: const {'synced_entities'},
            query: FxFormat.historyVisible,
          )
          .listen((v) {
            if (mounted) setState(() => _fxHistoryOn = v);
          });
    }
    final features = getIt<BusinessFeaturesService>();
    _featuresSub = features.changes.listen((f) {
      if (mounted) {
        setState(() {
          _shiftsOn = f.shiftsEnabled;
          _accountOn = f.onAccount;
          _countOn = f.stockCount;
        });
      }
    });
    features.load().then((f) {
      if (mounted) {
        setState(() {
          _shiftsOn = f.shiftsEnabled;
          _accountOn = f.onAccount;
          _countOn = f.stockCount;
        });
      }
    });
  }

  @override
  void dispose() {
    _featuresSub?.cancel();
    _fxSub?.cancel();
    super.dispose();
  }

  Future<void> _loadPin() async {
    final id = _userId;
    if (id == null || id.isEmpty) return;
    final enrolled = await getIt<PinVaultService>().isUserEnrolled(id);
    if (!mounted) return;
    setState(() => _pinEnrolled = enrolled);
  }

  bool _locking = false;

  Future<void> _lock() async {
    if (_locking) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    _locking = true;
    final enrolled = await getIt<PinVaultService>().hasAnyEnrolled();
    _locking = false;
    if (!enrolled || !mounted) return;
    navigator.pushNamedAndRemoveUntil(
      RouteStrings.pinUnlockScreen,
      (route) => false,
      arguments: {'autoBiometric': false},
    );
  }

  String _roleLabel() {
    final tr = context.tr;
    final p = widget.permissions;
    if (p.isOwner) return tr.mrRoleOwner;
    if (p.isManager) return tr.mrRoleManager;
    return tr.mrRoleCashier;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final perms = widget.permissions;
    final nav = Navigator.of(context);

    // Ordered by how often the work is done. Sales and returns is one door:
    // a return starts from a sale.
    final manage = <Widget>[
      if (perms.canAccessSalesHistory)
        SettingsRow(
          tile: DsIconTileTone.blue,
          icon: PhosphorIconsFill.receipt,
          title: tr.mrSalesReturns,
          onTap: () => nav.pushNamed(RouteStrings.salesHistoryScreen),
        ),
      if (perms.canAccessCustomers)
        SettingsRow(
          tile: DsIconTileTone.teal,
          icon: PhosphorIconsFill.addressBook,
          title: tr.mrCustomers,
          onTap: () => nav.pushNamed(RouteStrings.customersScreen),
        ),
      if (_countOn && perms.canAccessInventory)
        SettingsRow(
          tile: DsIconTileTone.violet,
          icon: PhosphorIconsFill.list,
          title: tr.scEntry,
          onTap: () {
            final picked = context.read<PosBloc>().state.selectedShopId;
            final shop = (picked != null && picked.isNotEmpty)
                ? picked
                : widget.profile.defaultShopId;
            if (shop == null || shop.isEmpty) return;
            nav.push(
              MaterialPageRoute<void>(
                builder: (_) => StockCountScreen(shopId: shop),
              ),
            );
          },
        ),
      if (perms.canAccessInventory)
        SettingsRow(
          tile: DsIconTileTone.orange,
          icon: PhosphorIconsFill.hourglass,
          title: tr.xrTitle,
          onTap: () {
            final picked = context.read<PosBloc>().state.selectedShopId;
            final shop = (picked != null && picked.isNotEmpty)
                ? picked
                : widget.profile.defaultShopId;
            if (shop == null || shop.isEmpty) return;
            openExpiryReport(context, shopId: shop);
          },
        ),
      // Customers has the Owes filter; only roles without it need this row.
      if (_accountOn && !perms.canAccessCustomers)
        SettingsRow(
          tile: DsIconTileTone.red,
          icon: PhosphorIconsFill.notebook,
          title: tr.dtDebtsTitle,
          onTap: () => nav.pushNamed(RouteStrings.debtsScreen),
        ),
      if (_shiftsOn && perms.canAccessSalesHistory)
        SettingsRow(
          tile: DsIconTileTone.sky,
          icon: PhosphorIconsFill.clock,
          title: tr.sfTitle,
          onTap: () => nav.pushNamed(RouteStrings.shiftsScreen),
        ),
      if (perms.canAccessReports)
        SettingsRow(
          tile: DsIconTileTone.green,
          icon: PhosphorIconsFill.chartBar,
          title: tr.mrReports,
          onTap: () => nav.pushNamed(RouteStrings.reportsScreen),
        ),
      if (!perms.isCashier && perms.canAccessCategories)
        SettingsRow(
          tile: DsIconTileTone.indigo,
          icon: PhosphorIconsFill.squaresFour,
          title: tr.mrCategories,
          onTap: () => nav.pushNamed(RouteStrings.categoriesScreen),
        ),
      if (perms.canAccessUsers)
        SettingsRow(
          tile: DsIconTileTone.pink,
          icon: PhosphorIconsFill.usersThree,
          title: tr.mrTeam,
          onTap: () => nav.pushNamed(RouteStrings.cashiersScreen),
        ),
      // Managers reach the rate history here; the owner has it in Settings.
      if (perms.isManager && _fxHistoryOn)
        SettingsRow(
          tile: DsIconTileTone.green,
          icon: PhosphorIconsFill.currencyDollar,
          title: tr.fxHistory,
          onTap: () => nav.pushNamed(RouteStrings.fxHistoryScreen),
        ),
      if (perms.isOwner || perms.isManager)
        SettingsRow(
          tile: DsIconTileTone.brown,
          icon: PhosphorIconsFill.desktop,
          title: tr.tlTitle,
          onTap: () => nav.pushNamed(
            RouteStrings.tillsScreen,
            arguments: context.read<AuthBloc>().state.defaultBusiness?.id,
          ),
        ),
    ];

    return DsPage.tab(
      title: tr.mrTitle,
      bodyBuilder: (context, controller) => ListView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          DsPage.contentTop(context) + ds.space.xs,
          ds.space.md,
          // Inside the shell this is the tab bar (and cart strip) height.
          MediaQuery.paddingOf(context).bottom + ds.space.lg,
        ),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ds.space.xl,
            children: [
              Builder(
                builder: (context) {
                  final business = watchBusiness(context);
                  return AccountCard(
                    name: widget.profile.fullName?.trim() ?? '',
                    phone: widget.profile.phone?.trim() ?? '',
                    role: _roleLabel(),
                    businessName: business?.name,
                    logoUrl: business?.logo,
                    onProfileTap: () =>
                        nav.pushNamed(RouteStrings.profileScreen),
                    onBusinessTap: perms.isOwner
                        ? () => nav.pushNamed(RouteStrings.businessDetailScreen)
                        : null,
                  );
                },
              ),
              if (manage.isNotEmpty)
                SettingsGroup(header: tr.mrManage, children: manage),
              SettingsGroup(
                header: tr.mrThisDevice,
                children: [
                  BlocBuilder<PrinterBloc, PrinterState>(
                    // Scanning and print progress must not rebuild the row.
                    buildWhen: (p, c) =>
                        p.savedPrinter != c.savedPrinter ||
                        p.status.isConnected != c.status.isConnected,
                    builder: (context, state) {
                      final saved = state.hasSavedPrinter;
                      final connected = saved && state.status.isConnected;
                      return SettingsRow(
                        tile: DsIconTileTone.graphite,
                        icon: PhosphorIconsFill.printer,
                        title: tr.mrPrinter,
                        value: !saved
                            ? tr.mrPrinterNotSetUp
                            : connected
                            ? tr.mrPrinterConnected
                            : tr.mrPrinterNotConnected,
                        dot: saved,
                        valueTone: connected
                            ? SettingsValueTone.positive
                            : SettingsValueTone.muted,
                        onTap: () =>
                            nav.pushNamed(RouteStrings.printerSettingsScreen),
                      );
                    },
                  ),
                  BlocBuilder<OfflineStatusBloc, OfflineStatusState>(
                    bloc: getIt<OfflineStatusBloc>(),
                    buildWhen: (p, c) =>
                        p.pendingSalesCount != c.pendingSalesCount,
                    builder: (context, state) {
                      final n = state.pendingSalesCount;
                      return SettingsRow(
                        tile: DsIconTileTone.mint,
                        // The icon tells the state before the text does.
                        icon: n > 0
                            ? PhosphorIconsFill.cloudArrowUp
                            : PhosphorIconsFill.cloudCheck,
                        title: tr.mrSync,
                        value: n > 0 ? tr.mrSyncWaiting(n) : tr.mrSyncUpToDate,
                        valueTone: n > 0
                            ? SettingsValueTone.warning
                            : SettingsValueTone.normal,
                        onTap: () =>
                            nav.pushNamed(RouteStrings.pendingSyncScreen),
                      );
                    },
                  ),
                  if (_pinEnrolled)
                    SettingsRow(
                      tile: DsIconTileTone.yellow,
                      icon: PhosphorIconsFill.lockSimple,
                      title: tr.mrLockNow,
                      chevron: false,
                      onTap: _lock,
                    ),
                ],
              ),
              SettingsGroup(
                children: [
                  SettingsRow(
                    tile: DsIconTileTone.gray,
                    icon: PhosphorIconsFill.gearSix,
                    title: tr.mrSettings,
                    onTap: () => nav.pushNamed(RouteStrings.appSettingsScreen),
                  ),
                ],
              ),
              // TODO(support-number): add the WhatsApp support row once
              // the real support number is known.
              DsList(
                hasBackground: true,
                spacing: DsSpace.zero,
                children: [
                  DsListItem(
                    onTap: () => confirmLogout(context),
                    minRowHeight: 52,
                    child: SizedBox(
                      width: double.infinity,
                      child: DsText.body(
                        tr.mrSignOut,
                        align: TextAlign.center,
                        color: ds.color.systemNegativeForegroundPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
