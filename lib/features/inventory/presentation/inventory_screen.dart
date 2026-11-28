import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/stock_list_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_report_screen.dart';
import 'package:amana_pos/features/inventory/presentation/premium/sheets/inbound_sheet.dart'
    show showInboundHistorySheet;
import 'package:amana_pos/features/inventory/presentation/premium/sheets/vendors_sheet.dart';
import 'package:amana_pos/features/inventory/presentation/stock_finder_screen.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/nav_shell.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/features/products/presentation/widgets/products_states.dart';
import 'package:amana_pos/features/stockcount/presentation/stock_count_screen.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/widgets/app_filter_chip.dart';
import 'package:amana_pos/widgets/app_group.dart';
import 'package:amana_pos/widgets/app_large_title.dart';
import 'package:amana_pos/widgets/app_search_field.dart';
import 'package:amana_pos/widgets/app_swipe_actions.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Stock tab: find a product, add stock, count the shelf. The list is a
/// bounded window over the local database (any catalog size costs the same);
/// the chip numbers are exact counters over every product.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, this.cubit, this.shopId});

  /// Tests inject a cubit; the app builds its own.
  final StockListCubit? cubit;
  final String? shopId;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _search = TextEditingController();
  late final StockListCubit _cubit;
  late final bool _ownsCubit;

  @override
  void initState() {
    super.initState();
    final injected = widget.cubit;
    _ownsCubit = injected == null;
    _cubit =
        injected ??
        StockListCubit(
          store: getIt<StockListStore>(),
          shopId: _shopId(),
          changes: getIt<DbChangeNotifier>().changes,
        );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shop can change while this tab lives (shop switch, profile load).
    if (widget.shopId == null) _syncShop();
  }

  @override
  void dispose() {
    _search.dispose();
    if (_ownsCubit) _cubit.close();
    super.dispose();
  }

  String? _shopId() {
    if (widget.shopId != null) return widget.shopId;
    final pos = context.read<PosBloc>().state.selectedShopId;
    if (pos != null && pos.isNotEmpty) return pos;
    final d = context.read<AuthBloc>().state.profile?.defaultShopId;
    return (d == null || d.isEmpty) ? null : d;
  }

  void _syncShop() => _cubit.setShop(_shopId());

  Future<void> _addStock() async {
    final shop = _shopId();
    if (shop == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => StockFinderScreen(shopId: shop)),
    );
  }

  void _openCount() {
    final shop = _shopId();
    if (shop == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => StockCountScreen(shopId: shop)),
    );
  }

  Future<void> _scan() async {
    final code = await Navigator.of(
      context,
    ).pushNamed<String>(RouteStrings.barcodeScannerScreen);
    if (!mounted || code == null || code.trim().isEmpty) return;
    _search.text = code.trim();
    _cubit.setQuery(code);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (widget.shopId == null) {
      // Dependencies, so a shop change reaches didChangeDependencies.
      context.select<PosBloc, String?>((b) => b.state.selectedShopId);
      context.select<AuthBloc, String?>((b) => b.state.profile?.defaultShopId);
    }
    final premium = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canUseInventoryInboundReceiving,
    );
    final bottomInset =
        NavShell.contentHeight + MediaQuery.viewPaddingOf(context).bottom + 20;

    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDims.s4,
                  44,
                  AppDims.s4,
                  0,
                ),
                child: _Header(
                  search: _search,
                  onAdd: _addStock,
                  onCount: _openCount,
                  onScan: _scan,
                  onQuery: _cubit.setQuery,
                ),
              ),
              Expanded(
                child: _StockList(
                  premium: premium,
                  bottomInset: bottomInset,
                  onShopMaybeChanged: _syncShop,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.search,
    required this.onAdd,
    required this.onCount,
    required this.onScan,
    required this.onQuery,
  });

  final TextEditingController search;
  final VoidCallback onAdd;
  final VoidCallback onCount;
  final VoidCallback onScan;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final features = getIt<BusinessFeaturesService>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StreamBuilder<BusinessFeatures>(
          stream: features.changes,
          initialData: features.current,
          builder: (context, snap) {
            final showCount = snap.data?.stockCount ?? true;
            return AppLargeTitle(
              title: tr.navInventory,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showCount) ...[
                    StockPill(label: tr.skCount, onTap: onCount),
                    const SizedBox(width: AppDims.s2),
                  ],
                  StockPill(label: tr.stAddStock, onTap: onAdd, filled: true),
                ],
              ),
            );
          },
        ),
        AppSearchField(
          controller: search,
          hint: tr.pcSearchHint,
          debounce: const Duration(milliseconds: 250),
          onChanged: onQuery,
          onSubmitted: onQuery,
          actionIcon: PhosphorIconsRegular.scan,
          onAction: onScan,
        ),
        const SizedBox(height: AppDims.s3),
        const _Chips(),
        const SizedBox(height: AppDims.s2),
      ],
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocBuilder<StockListCubit, StockListState>(
      buildWhen: (p, c) =>
          p.filter != c.filter ||
          p.counts != c.counts ||
          p.countsLoaded != c.countsLoaded ||
          p.searching != c.searching,
      builder: (context, s) {
        final cubit = context.read<StockListCubit>();
        final selected = s.searching ? StockFilter.all : s.filter;
        int? n(int v) => s.countsLoaded ? v : null;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              AppFilterChip(
                label: tr.stAttention,
                selected: selected == StockFilter.attention,
                count: n(s.counts.attention),
                tone: s.counts.attention > 0
                    ? AppChipTone.warning
                    : AppChipTone.neutral,
                onTap: () => cubit.setFilter(StockFilter.attention),
              ),
              const SizedBox(width: AppDims.s2),
              AppFilterChip(
                label: tr.skAll,
                selected: selected == StockFilter.all,
                count: n(s.counts.all),
                onTap: () => cubit.setFilter(StockFilter.all),
              ),
              const SizedBox(width: AppDims.s2),
              AppFilterChip(
                label: tr.stExpiring,
                selected: selected == StockFilter.expiring,
                count: n(s.counts.expiring),
                tone: s.counts.expiring > 0
                    ? AppChipTone.warning
                    : AppChipTone.neutral,
                onTap: () => cubit.setFilter(StockFilter.expiring),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StockList extends StatefulWidget {
  const _StockList({
    required this.premium,
    required this.bottomInset,
    required this.onShopMaybeChanged,
  });

  final bool premium;
  final double bottomInset;
  final VoidCallback onShopMaybeChanged;

  @override
  State<_StockList> createState() => _StockListState();
}

class _StockListState extends State<_StockList> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.onShopMaybeChanged();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocBuilder<StockListCubit, StockListState>(
      buildWhen: (p, c) => p.version != c.version,
      builder: (context, s) {
        final cubit = context.read<StockListCubit>();
        final count = cubit.itemCount;

        Widget? message;
        if (cubit.windowFailed && count <= 40 && cubit.itemAt(0) == null) {
          message = ProductsStateCard(
            icon: PhosphorIconsRegular.wifiSlash,
            tone: ProductsStateTone.danger,
            title: tr.somethingWentWrong,
            body: tr.pcErrorBody,
            actionLabel: tr.retry,
            onAction: cubit.reload,
          );
        } else if (cubit.windowEmpty) {
          message = _emptyCard(context, s);
        }

        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            if (message != null)
              SliverPadding(
                padding: const EdgeInsets.all(AppDims.s4),
                sliver: SliverToBoxAdapter(child: message),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
                sliver: SliverFixedExtentList(
                  itemExtent: kStockRowExtent,
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _Row(index: i, filter: s.filter),
                    childCount: cubit.windowReady ? count : 6,
                  ),
                ),
              ),
            if (s.filter == StockFilter.expiring && !s.searching)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppDims.s4),
                  child: Pressable(
                    onTap: () {
                      final shop = context.read<StockListCubit>().shopId;
                      if (shop != null) openExpiryReport(context, shopId: shop);
                    },
                    child: Text(
                      tr.skOpenExpiryReport,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.appColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.premium)
              const SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: AppDims.s4),
                sliver: SliverToBoxAdapter(child: _MoreGroup()),
              ),
            SliverToBoxAdapter(child: SizedBox(height: widget.bottomInset)),
          ],
        );
      },
    );
  }

  Widget _emptyCard(BuildContext context, StockListState s) {
    final tr = context.tr;
    if (s.searching) {
      return ProductsStateCard(
        icon: PhosphorIconsRegular.magnifyingGlass,
        title: tr.skNoMatch,
        body: '',
      );
    }
    return switch (s.filter) {
      StockFilter.attention => ProductsStateCard(
        icon: PhosphorIconsRegular.checkCircle,
        title: tr.skAllStockedTitle,
        body: tr.skAllStockedBody,
      ),
      StockFilter.expiring => ProductsStateCard(
        icon: PhosphorIconsRegular.checkCircle,
        title: tr.skNothingExpiring,
        body: '',
      ),
      StockFilter.all => ProductsStateCard(
        icon: PhosphorIconsRegular.package,
        title: tr.skNoProducts,
        body: '',
      ),
    };
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.index, required this.filter});

  final int index;
  final StockFilter filter;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StockListCubit>();
    final row = cubit.itemAt(index);
    if (row == null) return const StockSkeletonRow();
    final tr = context.tr;
    final colors = context.appColors;
    final expiring = filter == StockFilter.expiring && !cubit.state.searching;

    String subtitle = '';
    Color? subColor;
    String? qty;
    String? caption;
    if (expiring && row.expiryDate != null) {
      final d = DateTime.tryParse(row.expiryDate!);
      if (d != null) {
        final now = DateTime.now();
        final days = DateTime(
          d.year,
          d.month,
          d.day,
        ).difference(DateTime(now.year, now.month, now.day)).inDays;
        subtitle = days < 0
            ? tr.skExpired('${-days}')
            : days == 0
            ? tr.skExpiresToday
            : tr.skExpiresIn('$days');
        subColor = days <= 0 ? colors.danger : colors.warning;
      }
      qty = formatBatch(row.batchQty);
      caption = tr.skUnits(qty);
    }

    return AppSwipeActions(
      actions: [
        AppSwipeAction(
          label: tr.skAdd,
          icon: PhosphorIconsRegular.plus,
          color: colors.primary,
          onTap: () => openUpdateStock(context, product: row.product),
        ),
        if (getIt<BusinessFeaturesService>().current.stockCount)
          AppSwipeAction(
            label: tr.skCount,
            icon: PhosphorIconsRegular.list,
            color: colors.info,
            onTap: () => openUpdateStock(
              context,
              product: row.product,
              mode: UpdateStockMode.count,
            ),
          ),
      ],
      child: StockRowTile(
        row: row,
        subtitle: subtitle,
        subtitleColor: subColor,
        qty: expiring ? qty : null,
        caption: expiring ? caption : null,
        captionColor: expiring ? colors.textHint : null,
        onTap: () => openProductDetail(context, row.product),
      ),
    );
  }

  static String formatBatch(double? v) {
    if (v == null) return '0';
    return v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(2);
  }
}

/// Vendors and Receipts, only when the full inventory is enabled.
class _MoreGroup extends StatelessWidget {
  const _MoreGroup();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: AppGroup(
        header: tr.stMore,
        children: [
          AppGroupRow(
            icon: PhosphorIconsRegular.users,
            tint: AppTint.digital,
            title: tr.stVendors,
            onTap: () => showVendorsSheet(context),
          ),
          AppGroupRow(
            icon: PhosphorIconsRegular.receipt,
            tint: AppTint.neutral,
            title: tr.stReceipts,
            onTap: () => showInboundHistorySheet(context),
          ),
        ],
      ),
    );
  }
}
