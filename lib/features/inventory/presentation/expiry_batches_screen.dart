import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_batches_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_widgets.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Every batch, soonest first: full screen, searchable, paged by keyset over
/// the indexed expiry date. Rows are a fixed height, so layout and memory
/// stay the same for 2 thousand or 2 million batches.
class ExpiryBatchesScreen extends StatefulWidget {
  const ExpiryBatchesScreen({
    super.key,
    required this.shopId,
    required this.showCost,
    required this.currency,
    this.initialFilter = BatchFilter.all,
    this.cubit,
    this.store,
    this.clock,
  });

  final String shopId;
  final bool showCost;
  final String currency;
  final BatchFilter initialFilter;

  /// Tests inject a cubit; the app builds its own.
  final ExpiryBatchesCubit? cubit;
  final ExpiryReportStore? store;
  final DateTime Function()? clock;

  @override
  State<ExpiryBatchesScreen> createState() => _ExpiryBatchesScreenState();
}

class _ExpiryBatchesScreenState extends State<ExpiryBatchesScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  static const Duration _searchDebounce = Duration(milliseconds: 250);
  late final ExpiryBatchesCubit _cubit;
  late final bool _ownsCubit;

  @override
  void initState() {
    super.initState();
    final injected = widget.cubit;
    _ownsCubit = injected == null;
    _cubit =
        injected ??
        ExpiryBatchesCubit(
          store: widget.store ?? getIt<ExpiryReportStore>(),
          shopId: widget.shopId,
          filter: widget.initialFilter,
          changes: getIt<DbChangeNotifier>().changes,
        );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    if (_ownsCubit) _cubit.close();
    super.dispose();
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
    final tr = context.tr;
    final ds = context.ds;
    return BlocProvider.value(
      value: _cubit,
      child: DsPage.pushed(
        title: tr.xrAllBatches,
        child: _BatchList(
          showCost: widget.showCost,
          currency: widget.currency,
          clock: widget.clock ?? DateTime.now,
          headerSlivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                MediaQuery.paddingOf(context).top + ds.space.sm,
                ds.space.md,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: DsSearchField(
                  controller: _search,
                  placeholder: tr.pcSearchHint,
                  onChanged: _onQuery,
                  onSubmitted: _submitQuery,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                ds.space.sm,
                ds.space.md,
                ds.space.xs,
              ),
              sliver: const SliverToBoxAdapter(child: _Chips()),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryBatchesCubit, ExpiryBatchesState>(
      buildWhen: (p, c) =>
          p.filter != c.filter ||
          p.counts != c.counts ||
          p.countsLoaded != c.countsLoaded,
      builder: (context, s) {
        final cubit = context.read<ExpiryBatchesCubit>();
        Widget chip(BatchFilter f, String label) {
          final n = s.counts.of(f);
          return DsChip.common(
            s.countsLoaded ? '$label  $n' : label,
            selected: s.filter == f,
            onTap: () => cubit.setFilter(f),
          );
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: ds.space.xs,
            children: [
              chip(BatchFilter.all, tr.skAll),
              chip(BatchFilter.expired, tr.xrFilterExpired),
              chip(BatchFilter.week, tr.xrFilterWeek),
              chip(BatchFilter.month, tr.xrFilterMonth),
            ],
          ),
        );
      },
    );
  }
}

class _BatchList extends StatelessWidget {
  const _BatchList({
    required this.showCost,
    required this.currency,
    required this.clock,
    required this.headerSlivers,
  });

  final bool showCost;
  final String currency;
  final DateTime Function() clock;
  final List<Widget> headerSlivers;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryBatchesCubit, ExpiryBatchesState>(
      buildWhen: (p, c) => p.version != c.version,
      builder: (context, s) {
        final cubit = context.read<ExpiryBatchesCubit>();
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
          message = DsEmptyView(
            icon: s.searching
                ? PhosphorIconsRegular.magnifyingGlass
                : PhosphorIconsRegular.checkCircle,
            title: s.searching ? tr.skNoMatch : tr.skNothingExpiring,
          );
        }
        final bottom = MediaQuery.viewPaddingOf(context).bottom + ds.space.xl;
        return CustomScrollView(
          clipBehavior: Clip.none,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            ...headerSlivers,
            if (message != null)
              SliverPadding(
                padding: EdgeInsets.all(ds.space.md),
                sliver: SliverToBoxAdapter(child: message),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                sliver: SliverFixedExtentList(
                  itemExtent: ds.space(kStockRowExtent),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _Row(
                      index: i,
                      showCost: showCost,
                      currency: currency,
                      today: clock(),
                    ),
                    childCount: cubit.windowReady ? count : 6,
                  ),
                ),
              ),
            SliverToBoxAdapter(child: DsGap.v(bottom)),
          ],
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.index,
    required this.showCost,
    required this.currency,
    required this.today,
  });

  final int index;
  final bool showCost;
  final String currency;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final row = context.read<ExpiryBatchesCubit>().itemAt(index);
    if (row == null) return const ExpirySkeletonRow();
    final tr = context.tr;
    return DsSwipeActions(
      actions: [
        DsSwipeAction(
          label: tr.xrDetails,
          icon: PhosphorIconsRegular.info,
          tone: DsSwipeTone.info,
          onPressed: () => openProductDetail(context, row.product),
        ),
        DsSwipeAction(
          label: tr.remove,
          icon: PhosphorIconsRegular.minus,
          tone: DsSwipeTone.negative,
          onPressed: () => openUpdateStock(
            context,
            product: row.product,
            mode: UpdateStockMode.remove,
          ),
        ),
      ],
      child: ExpiryBatchTile(
        row: row,
        today: today,
        showCost: showCost,
        currency: currency,
        onTap: () => openProductDetail(context, row.product),
      ),
    );
  }
}
