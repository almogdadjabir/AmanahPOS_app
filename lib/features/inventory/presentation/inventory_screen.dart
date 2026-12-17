import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/core/time/business_clock.dart';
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
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/features/products/presentation/widgets/products_filter_bar.dart'
    show showProductCategorySheet;
import 'package:amana_pos/features/stockcount/presentation/stock_count_screen.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';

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
  Timer? _debounce;
  static const Duration _searchDebounce = Duration(milliseconds: 250);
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
    _debounce?.cancel();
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

  void _onQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(_searchDebounce, () => _cubit.setQuery(value));
  }

  void _submitQuery(String value) {
    _debounce?.cancel();
    _cubit.setQuery(value);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    if (widget.shopId == null) {
      // Dependencies, so a shop change reaches didChangeDependencies.
      context.select<PosBloc, String?>((b) => b.state.selectedShopId);
      context.select<AuthBloc, String?>((b) => b.state.profile?.defaultShopId);
    }
    final premium = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canUseInventoryInboundReceiving,
    );
    final bottomInset =
        NavShell.contentHeight +
        MediaQuery.viewPaddingOf(context).bottom +
        ds.space.lg;

    return BlocProvider.value(
      value: _cubit,
      child: DsPage.tab(
        title: context.tr.navInventory,
        bodyBuilder: (context, controller) => _StockList(
          premium: premium,
          bottomInset: bottomInset,
          controller: controller,
          onShopMaybeChanged: _syncShop,
          headerSlivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                DsPage.contentTop(context),
                ds.space.md,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: _Title(onAdd: _addStock, onCount: _openCount),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: ds.space.md),
              sliver: SliverToBoxAdapter(
                child: DsSearchField(
                  controller: _search,
                  placeholder: context.tr.pcSearchHint,
                  onChanged: _onQuery,
                  onSubmitted: _submitQuery,
                  trailing: DsButton.ghost(
                    icon: PhosphorIconsRegular.scan,
                    semanticLabel: context.tr.pcSearchHint,
                    onPressed: _scan,
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: _Chips()),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.onAdd, required this.onCount});

  final VoidCallback onAdd;
  final VoidCallback onCount;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final features = getIt<BusinessFeaturesService>();
    final total = context.select<StockListCubit, int?>(
      (c) => c.state.countsLoaded ? c.state.counts.all : null,
    );
    final attention = context.select<StockListCubit, int>(
      (c) => c.state.countsLoaded ? c.state.counts.attention : 0,
    );
    return StreamBuilder<BusinessFeatures>(
      stream: features.changes,
      initialData: features.current,
      builder: (context, snap) {
        final showCount = snap.data?.stockCount ?? true;
        return DsLargeTitle(
          title: tr.navInventory,
          // Only products that track stock are here (the Products screen
          // also lists the ones that do not): say so, with what needs a look.
          subtitle: total == null
              ? null
              : attention > 0
              ? '${tr.skTrackedCount(total)} · ${tr.skAttentionCount(attention)}'
              : tr.skTrackedCount(total),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space.xs,
            children: [
              if (showCount)
                DsButton.secondary(
                  label: tr.skCount,
                  size: DsButtonSize.md,
                  onPressed: onCount,
                ),
              DsButton.primary(
                label: tr.stAddStock,
                size: DsButtonSize.md,
                onPressed: onAdd,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One scrolling row: the category menu, as on Products, then what to show.
class _Chips extends StatelessWidget {
  const _Chips();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<StockListCubit, StockListState>(
      buildWhen: (p, c) =>
          p.filter != c.filter ||
          p.counts != c.counts ||
          p.countsLoaded != c.countsLoaded ||
          p.categoryId != c.categoryId ||
          p.categories != c.categories ||
          p.searching != c.searching,
      builder: (context, s) {
        final cubit = context.read<StockListCubit>();
        // Search looks at every product, so no filter shows as active.
        final selected = s.searching ? null : s.filter;
        String label(String text, int count) =>
            s.countsLoaded ? '$text  $count' : text;
        String? category;
        if (s.categoryId != null && !s.searching) {
          for (final c in s.categories) {
            if (c.id == s.categoryId) category = c.name?.trim();
          }
          if (category == null || category.isEmpty) category = tr.category;
        }

        Future<void> pickCategory() async {
          final picked = await showProductCategorySheet(
            context,
            categories: s.categories,
            selectedId: s.categoryId,
          );
          if (picked == null) return;
          cubit.setCategory(picked.isEmpty ? null : picked);
        }

        final chips = [
          category == null
              ? DsChip.disclosure(tr.pcChipCategory, onTap: pickCategory)
              : DsChip.common(category, selected: true, onTap: pickCategory),
          DsChip.common(
            label(tr.stAttention, s.counts.attention),
            selected: selected == StockFilter.attention,
            onTap: () => cubit.setFilter(StockFilter.attention),
          ),
          if (s.counts.negative > 0 || selected == StockFilter.negative)
            DsChip.common(
              label(tr.stNegativeChip, s.counts.negative),
              selected: selected == StockFilter.negative,
              onTap: () => cubit.setFilter(StockFilter.negative),
            ),
          DsChip.common(
            label(tr.skAll, s.counts.all),
            selected: selected == StockFilter.all,
            onTap: () => cubit.setFilter(StockFilter.all),
          ),
          DsChip.common(
            label(tr.stExpiring, s.counts.expiring),
            selected: selected == StockFilter.expiring,
            onTap: () => cubit.setFilter(StockFilter.expiring),
          ),
        ];
        // The padding is inside the scroll view: chips slide to the screen's
        // edge instead of being cut at the page margin.
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: ds.space.md,
            vertical: ds.space.xs,
          ),
          child: Row(spacing: ds.space.xs, children: chips),
        );
      },
    );
  }
}

class _StockList extends StatefulWidget {
  const _StockList({
    required this.premium,
    required this.bottomInset,
    required this.controller,
    required this.onShopMaybeChanged,
    required this.headerSlivers,
  });

  final bool premium;
  final double bottomInset;
  final ScrollController controller;
  final VoidCallback onShopMaybeChanged;

  /// Title, search and the chips, scrolled with the rows.
  final List<Widget> headerSlivers;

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
    final ds = context.ds;
    return BlocBuilder<StockListCubit, StockListState>(
      buildWhen: (p, c) => p.version != c.version,
      builder: (context, s) {
        final cubit = context.read<StockListCubit>();
        final count = cubit.itemCount;

        Widget? message;
        if (cubit.windowFailed && count <= 40 && cubit.itemAt(0) == null) {
          message = DsErrorView(
            title: tr.somethingWentWrong,
            message: tr.pcErrorBody,
            retryLabel: tr.retry,
            onRetry: cubit.reload,
            icon: PhosphorIconsRegular.wifiSlash,
          );
        } else if (cubit.windowEmpty) {
          message = _emptyCard(context, s);
        }

        return CustomScrollView(
          controller: widget.controller,
          clipBehavior: Clip.none,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            ...widget.headerSlivers,
            if (message != null)
              SliverPadding(
                padding: EdgeInsets.all(ds.space.md),
                sliver: SliverToBoxAdapter(child: message),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                sliver: DsSliverList.builder(
                  hasBackground: true,
                  hasDivider: true,
                  itemExtent: stockRowExtent(context),
                  itemCount: cubit.windowReady ? count : 6,
                  itemBuilder: (context, i) => _Row(index: i, filter: s.filter),
                ),
              ),
            if (s.filter == StockFilter.expiring && !s.searching)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(ds.space.md),
                  child: DsButton.secondary(
                    label: tr.skOpenExpiryReport,
                    size: DsButtonSize.md,
                    onPressed: () {
                      final shop = context.read<StockListCubit>().shopId;
                      if (shop != null) openExpiryReport(context, shopId: shop);
                    },
                  ),
                ),
              ),
            if (widget.premium)
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                sliver: const SliverToBoxAdapter(child: _MoreGroup()),
              ),
            SliverToBoxAdapter(child: DsGap.v(widget.bottomInset)),
          ],
        );
      },
    );
  }

  Widget _emptyCard(BuildContext context, StockListState s) {
    final tr = context.tr;
    if (s.searching || (s.categoryId != null && s.filter == StockFilter.all)) {
      return DsEmptyView(
        icon: PhosphorIconsRegular.magnifyingGlass,
        title: tr.skNoMatch,
      );
    }
    return switch (s.filter) {
      StockFilter.attention => DsEmptyView(
        icon: PhosphorIconsRegular.checkCircle,
        title: tr.skAllStockedTitle,
        message: tr.skAllStockedBody,
      ),
      StockFilter.negative => DsEmptyView(
        icon: PhosphorIconsRegular.checkCircle,
        title: tr.skNoNegative,
      ),
      StockFilter.expiring => DsEmptyView(
        icon: PhosphorIconsRegular.checkCircle,
        title: tr.skNothingExpiring,
      ),
      StockFilter.all => DsEmptyView(
        icon: PhosphorIconsRegular.package,
        title: tr.skNoProducts,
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
    final c = context.ds.color;
    final expiring = filter == StockFilter.expiring && !cubit.state.searching;

    // Identity first: two "A4 paper" rows are told apart by SKU / code.
    final identity = productIdentity(row.product);
    String subtitle = identity ?? '';
    Color? subColor;
    String? qty;
    String? caption;
    if (expiring && row.expiryDate != null) {
      final d = DateTime.tryParse(row.expiryDate!);
      if (d != null) {
        final now = businessWallNow();
        final days = DateTime(
          d.year,
          d.month,
          d.day,
        ).difference(DateTime(now.year, now.month, now.day)).inDays;
        final when = days < 0
            ? tr.exExpiredAgo(-days)
            : days == 0
            ? tr.skExpiresToday
            : tr.skExpiresIn(days);
        subtitle = identity == null ? when : '$identity · $when';
        subColor = days <= 0
            ? c.systemNegativeForegroundPrimary
            : c.systemWarningForegroundPrimary;
      }
      qty = formatQtyUnit(context, row.batchQty ?? 0, row.product.unit);
      final plain = double.tryParse(qty) != null;
      caption = plain ? tr.skUnits(qty) : null;
    }

    return DsSwipeActions(
      actions: [
        DsSwipeAction(
          label: tr.skAdd,
          icon: PhosphorIconsRegular.plus,
          tone: DsSwipeTone.positive,
          onPressed: () => openUpdateStock(context, product: row.product),
        ),
        if (getIt<BusinessFeaturesService>().current.stockCount)
          DsSwipeAction(
            label: tr.skCount,
            icon: PhosphorIconsRegular.list,
            tone: DsSwipeTone.info,
            onPressed: () => openUpdateStock(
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
        captionColor: expiring && caption != null
            ? c.globalForegroundTertiary
            : null,
        onTap: () => openProductDetail(context, row.product),
      ),
    );
  }
}

/// Vendors and Receipts, only when the full inventory is enabled.
class _MoreGroup extends StatelessWidget {
  const _MoreGroup();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.only(top: ds.space.xl),
      child: DsList(
        header: DsListHeader(title: tr.stMore),
        hasBackground: true,
        hasDivider: true,
        children: [
          DsListItem(
            leading: DsListLeading.glyph(PhosphorIconsRegular.users),
            trailing: const DsListTrailing(
              variant: DsListTrailingVariant.chevron,
            ),
            onTap: () => showVendorsSheet(context),
            child: DsListText.oneLine(tr.stVendors),
          ),
          DsListItem(
            leading: DsListLeading.glyph(PhosphorIconsRegular.receipt),
            trailing: const DsListTrailing(
              variant: DsListTrailingVariant.chevron,
            ),
            onTap: () => showInboundHistorySheet(context),
            child: DsListText.oneLine(tr.stReceipts),
          ),
        ],
      ),
    );
  }
}
