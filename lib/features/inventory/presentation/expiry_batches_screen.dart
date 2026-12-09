import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_batches_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/update_stock_screen.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_widgets.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/features/products/presentation/widgets/products_filter_bar.dart'
    show ProductsFilterHeaderDelegate;
import 'package:amana_pos/features/products/presentation/widgets/products_states.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/widgets/app_filter_chip.dart';
import 'package:amana_pos/widgets/app_large_title.dart';
import 'package:amana_pos/widgets/app_nav_bar_overlay.dart';
import 'package:amana_pos/widgets/app_search_field.dart';
import 'package:amana_pos/widgets/app_swipe_actions.dart';
import 'package:flutter/material.dart';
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
    _search.dispose();
    if (_ownsCubit) _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final colors = context.appColors;
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: colors.background,
        body: AppNavBarOverlay(
          navBar: SettingsNavBar(
            backLabel: tr.xrTitle,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          child: NavBarScrollInset(
            child: _BatchList(
              showCost: widget.showCost,
              currency: widget.currency,
              clock: widget.clock ?? DateTime.now,
              headerSlivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
                  sliver: SliverToBoxAdapter(
                    child: AppLargeTitle(title: tr.xrAllBatches),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
                  sliver: SliverToBoxAdapter(
                    child: AppSearchField(
                      controller: _search,
                      hint: tr.pcSearchHint,
                      debounce: const Duration(milliseconds: 250),
                      onChanged: _cubit.setQuery,
                      onSubmitted: _cubit.setQuery,
                    ),
                  ),
                ),
                // Hides on the way down, returns on any pull back up.
                SliverPersistentHeader(
                  pinned: false,
                  floating: true,
                  delegate: ProductsFilterHeaderDelegate(
                    background: colors.background,
                    child: const Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppDims.s4,
                        AppDims.s3,
                        AppDims.s4,
                        AppDims.s2,
                      ),
                      child: _Chips(),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
    return BlocBuilder<ExpiryBatchesCubit, ExpiryBatchesState>(
      buildWhen: (p, c) =>
          p.filter != c.filter ||
          p.counts != c.counts ||
          p.countsLoaded != c.countsLoaded,
      builder: (context, s) {
        final cubit = context.read<ExpiryBatchesCubit>();
        AppFilterChip chip(
          BatchFilter f,
          String label, {
          AppChipTone tone = AppChipTone.neutral,
        }) {
          final n = s.counts.of(f);
          return AppFilterChip(
            label: label,
            selected: s.filter == f,
            count: s.countsLoaded ? n : null,
            tone: n > 0 ? tone : AppChipTone.neutral,
            onTap: () => cubit.setFilter(f),
          );
        }

        const gap = SizedBox(width: AppDims.s2);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              chip(BatchFilter.all, tr.skAll),
              gap,
              chip(
                BatchFilter.expired,
                tr.xrFilterExpired,
                tone: AppChipTone.warning,
              ),
              gap,
              chip(
                BatchFilter.week,
                tr.xrFilterWeek,
                tone: AppChipTone.warning,
              ),
              gap,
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
    return BlocBuilder<ExpiryBatchesCubit, ExpiryBatchesState>(
      buildWhen: (p, c) => p.version != c.version,
      builder: (context, s) {
        final cubit = context.read<ExpiryBatchesCubit>();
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
          message = ProductsStateCard(
            icon: s.searching
                ? PhosphorIconsRegular.magnifyingGlass
                : PhosphorIconsRegular.checkCircle,
            title: s.searching ? tr.skNoMatch : tr.skNothingExpiring,
            body: '',
          );
        }
        final bottom = MediaQuery.viewPaddingOf(context).bottom + AppDims.s6;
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
                padding: const EdgeInsets.all(AppDims.s4),
                sliver: SliverToBoxAdapter(child: message),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
                sliver: SliverFixedExtentList(
                  itemExtent: kStockRowExtent,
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
            SliverToBoxAdapter(child: SizedBox(height: bottom)),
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
    final colors = context.appColors;
    return AppSwipeActions(
      actions: [
        AppSwipeAction(
          label: tr.xrDetails,
          icon: PhosphorIconsRegular.info,
          color: colors.primary,
          onTap: () => openProductDetail(context, row.product),
        ),
        AppSwipeAction(
          label: tr.remove,
          icon: PhosphorIconsRegular.minus,
          color: colors.danger,
          onTap: () => openUpdateStock(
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
