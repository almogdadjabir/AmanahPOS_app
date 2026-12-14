import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/receipt/presentation/receipt_view.dart';
import 'package:amana_pos/features/returns/presentation/return_items_screen.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_history_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/sale_detail_screen.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sales_filter_bar.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sales_filter_sheets.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sales_row.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sales_states.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SalesHistoryScreen extends StatefulWidget {
  /// Returns entry: same list, but tapping a returnable sale opens the
  /// return flow and the screen closes once a return was recorded.
  final bool pickMode;

  /// Filters already on when the screen opens (from a report row).
  final SalesHistoryFilters? initialFilters;

  const SalesHistoryScreen({
    super.key,
    this.pickMode = false,
    this.initialFilters,
  });

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final filters = widget.initialFilters;
      context.read<SalesHistoryBloc>().add(
        filters == null
            ? const SalesHistoryStarted()
            : SalesHistoryFiltersChanged(filters),
      );
      if (widget.pickMode) _searchFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n.metrics.pixels < n.metrics.maxScrollExtent * 0.82) return false;
    final state = context.read<SalesHistoryBloc>().state;
    if (!state.hasMore || state.isLoading || state.items.isEmpty) return false;
    context.read<SalesHistoryBloc>().add(const SalesHistoryLoadMore());
    return false;
  }

  Future<void> _refresh() async {
    final bloc = context.read<SalesHistoryBloc>()
      ..add(const SalesHistoryRefreshed());
    await bloc.stream
        .firstWhere((s) => !s.isLoading)
        .timeout(const Duration(seconds: 6), onTimeout: () => bloc.state);
  }

  void _setFilters(SalesHistoryFilters f) =>
      context.read<SalesHistoryBloc>().add(SalesHistoryFiltersChanged(f));

  Future<void> _pickDate() async {
    final bloc = context.read<SalesHistoryBloc>();
    final next = await pickSalesDate(context, bloc.state.filters);
    if (next != null) bloc.add(SalesHistoryFiltersChanged(next));
  }

  Future<void> _pickPayment() async {
    final bloc = context.read<SalesHistoryBloc>();
    final next = await pickSalesPayment(context, bloc.state.filters);
    if (next != null) bloc.add(SalesHistoryFiltersChanged(next));
  }

  Future<void> _pickStatus() async {
    final bloc = context.read<SalesHistoryBloc>();
    final next = await pickSalesStatus(context, bloc.state.filters);
    if (next != null) bloc.add(SalesHistoryFiltersChanged(next));
  }

  void _clearFilters() {
    _searchCtrl.clear();
    final bloc = context.read<SalesHistoryBloc>();
    if (bloc.state.searchQuery.isNotEmpty) {
      bloc.add(const SalesHistorySearchChanged(''));
    }
    if (bloc.state.filters.isActive) {
      bloc.add(const SalesHistoryFiltersChanged(SalesHistoryFilters()));
    }
  }

  // ---- row actions -------------------------------------------------------

  Future<void> _open(SaleHistoryItem sale) async {
    if (widget.pickMode) {
      await _startReturn(sale);
      return;
    }
    final bloc = context.read<SalesHistoryBloc>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: SaleDetailScreen(item: sale),
        ),
      ),
    );
  }

  Future<void> _startReturn(SaleHistoryItem sale) async {
    final bloc = context.read<SalesHistoryBloc>();
    final updated = await ReturnItemsScreen.open(context, sale);
    if (updated == null) return;
    bloc.add(SalesHistoryItemReplaced(updated));
    if (mounted && widget.pickMode) Navigator.of(context).pop();
  }

  Future<void> _shareReceipt(SaleHistoryItem sale) =>
      showReceiptSheet(context, sale.clientSaleId);

  List<DsSwipeAction> _swipeActions(SaleHistoryItem sale) {
    final tr = context.tr;
    return [
      if (sale.canBeReturned)
        DsSwipeAction(
          label: tr.shSwipeReturn,
          icon: PhosphorIconsRegular.arrowUUpLeft,
          mirrorInRtl: true,
          tone: DsSwipeTone.brand,
          onPressed: () => _startReturn(sale),
        ),
      DsSwipeAction(
        label: tr.shSwipeReceipt,
        icon: PhosphorIconsRegular.receipt,
        tone: DsSwipeTone.neutral,
        onPressed: () => _shareReceipt(sale),
      ),
    ];
  }

  // ---- build -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final isOwner = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canAccessReports,
    );
    final showReports = isOwner && !widget.pickMode;

    return DsPage.pushed(
      title: widget.pickMode ? tr.rtPickTitle : tr.shTitle,
      showTitle: false,
      trailing: showReports
          ? DsPressable(
              onPressed: () =>
                  Navigator.of(context).pushNamed(RouteStrings.reportsScreen),
              child: DsIcon(
                PhosphorIconsRegular.chartBar,
                size: 24,
                color: context.ds.brand.brandForegroundPrimary,
                semanticLabel: tr.rpTitle,
              ),
            )
          : null,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: BlocBuilder<SalesHistoryBloc, SalesHistoryState>(
          builder: (context, state) => _body(context, state),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, SalesHistoryState state) {
    final ds = context.ds;
    final tr = context.tr;
    final bottom = MediaQuery.viewPaddingOf(context).bottom + ds.space.xl;

    final loading =
        state.items.isEmpty &&
        (state.status == SalesHistoryBlocStatus.initial ||
            state.status == SalesHistoryBlocStatus.loading);
    final failed = state.isFailure && state.items.isEmpty;
    final empty = !loading && !failed && state.items.isEmpty;

    final unsynced = state.items.where((s) => s.isOfflinePending).length;

    final Widget content;
    List<_DayGroup>? groups;
    if (loading) {
      content = const SalesSkeleton();
    } else if (failed) {
      content = Padding(
        padding: EdgeInsets.only(top: ds.space.sm),
        child: SalesStateCard(
          icon: PhosphorIconsRegular.wifiSlash,
          tone: SalesStateTone.danger,
          title: tr.shErrorTitle,
          body: tr.shErrorBody,
          actionLabel: tr.shTryAgain,
          onAction: () => context.read<SalesHistoryBloc>().add(
            const SalesHistoryRefreshed(),
          ),
        ),
      );
    } else if (empty) {
      content = Padding(
        padding: EdgeInsets.only(top: ds.space.sm),
        child: state.searchQuery.isNotEmpty || state.filters.isActive
            ? SalesStateCard(
                icon: PhosphorIconsRegular.receipt,
                title: tr.shEmptyTitle,
                body: tr.shEmptyBody,
                actionLabel: tr.shClearFilters,
                onAction: _clearFilters,
              )
            : SalesStateCard(
                icon: PhosphorIconsRegular.receipt,
                title: tr.shNoSalesTitle,
                body: tr.shNoSalesBody,
              ),
      );
    } else {
      groups = _group(context, state.items);
      content = const SizedBox.shrink();
    }

    final showCount = !loading && !failed;
    final count = state.totalCount ?? state.items.length;
    final gutter = EdgeInsets.symmetric(horizontal: ds.space.md);

    return CustomScrollView(
      clipBehavior: Clip.none,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(top: DsPage.contentTop(context)),
          sliver: CupertinoSliverRefreshControl(onRefresh: _refresh),
        ),
        SliverPadding(
          padding: gutter,
          sliver: SliverToBoxAdapter(
            child: DsLargeTitle(
              title: widget.pickMode ? tr.rtPickTitle : tr.shTitle,
              subtitle: widget.pickMode ? tr.rtPickSubtitle : null,
            ),
          ),
        ),
        SliverPadding(
          padding: gutter,
          sliver: SliverToBoxAdapter(
            child: DsSearchField(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              placeholder: tr.shSearchHint,
              onChanged: (q) => context.read<SalesHistoryBloc>().add(
                SalesHistorySearchChanged(q),
              ),
            ),
          ),
        ),
        SliverPersistentHeader(
          floating: true,
          delegate: SalesFilterHeaderDelegate(
            extent: ds.space(SalesFilterBar.height),
            background: ds.color.globalBackgroundBase,
            child: SalesFilterBar(
              filters: state.filters,
              unsyncedCount: unsynced,
              showUnsynced: !widget.pickMode,
              onDate: _pickDate,
              onPayment: _pickPayment,
              onStatus: _pickStatus,
              onClearDate: () => _setFilters(
                state.filters.copyWith(date: SalesDatePreset.any),
              ),
              onClearPayment: () =>
                  _setFilters(state.filters.copyWith(clearPayment: true)),
              onClearStatus: () =>
                  _setFilters(state.filters.copyWith(clearStatus: true)),
              onUnsynced: () => _setFilters(
                state.filters.copyWith(
                  onlyUnsynced: !state.filters.onlyUnsynced,
                ),
              ),
            ),
          ),
        ),
        if (showCount && !widget.pickMode)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              ds.space.xs2 / 2,
              ds.space.md,
              ds.space.xs,
            ),
            sliver: SliverToBoxAdapter(
              child: DsText.subheadline(
                tr.shCount(empty ? 0 : count),
                color: ds.color.globalForegroundSecondary,
              ),
            ),
          ),
        if (groups case final g?) ...[
          // Day groups build lazily: a long history no longer lays out every
          // row of every loaded page at once.
          SliverPadding(
            padding: gutter,
            sliver: SliverList.builder(
              itemCount: g.length,
              itemBuilder: (context, i) => SalesDayGroup(
                label: g[i].label,
                sales: g[i].sales,
                first: i == 0,
                pickMode: widget.pickMode,
                onTap: _open,
                swipeActions: widget.pickMode ? null : _swipeActions,
              ),
            ),
          ),
          if (state.isLoadingMore)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: ds.space.lg),
                child: const Center(child: DsSpinner()),
              ),
            ),
          SliverToBoxAdapter(child: SizedBox(height: bottom)),
        ] else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              ds.space.xs2 / 2,
              ds.space.md,
              bottom,
            ),
            sliver: SliverToBoxAdapter(child: content),
          ),
      ],
    );
  }

  List<_DayGroup> _group(BuildContext context, List<SaleHistoryItem> items) {
    final groups = <_DayGroup>[];
    for (final item in items) {
      final label = saleDayLabel(context, item.createdAt);
      if (groups.isEmpty || groups.last.label != label) {
        groups.add(_DayGroup(label));
      }
      groups.last.sales.add(item);
    }
    return groups;
  }
}

class _DayGroup {
  final String label;
  final List<SaleHistoryItem> sales = [];
  _DayGroup(this.label);
}
