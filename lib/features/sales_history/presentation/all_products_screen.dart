import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/widgets/app_filter_chip.dart';
import 'package:amana_pos/widgets/app_floating_header.dart';
import 'package:amana_pos/widgets/app_large_title.dart';
import 'package:amana_pos/widgets/app_nav_bar_overlay.dart';
import 'package:amana_pos/widgets/app_search_field.dart';
import 'package:flutter/material.dart';

/// Every product the report lists, searchable, with three orders: by value,
/// by quantity and slow movers. Compares each one with the previous period
/// when the report has it.
///
/// BACKEND GAP: the server sends only its `top_products` list and cannot page,
/// sort or search it, so "Slow movers" are the lowest sellers among the
/// products it sent, not the products that sold nothing (docs/BE_GAPS.md).
class AllProductsScreen extends StatefulWidget {
  const AllProductsScreen({
    super.key,
    required this.products,
    required this.previous,
    required this.money,
    required this.currency,
  });

  final List<SalesTopProduct> products;
  final List<SalesTopProduct> previous;
  final bool money;
  final String currency;

  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> {
  final _search = TextEditingController();
  final ValueNotifier<String> _query = ValueNotifier<String>('');
  late final ValueNotifier<ProductSort> _sort;

  @override
  void initState() {
    super.initState();
    _sort = ValueNotifier<ProductSort>(
      widget.money ? ProductSort.byValue : ProductSort.byQuantity,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    _query.dispose();
    _sort.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final colors = context.appColors;
    final prevById = {for (final p in widget.previous) p.productId: p};
    return Scaffold(
      backgroundColor: colors.background,
      body: AppNavBarOverlay(
        navBar: SettingsNavBar(backLabel: tr.rpTitle),
        child: NavBarScrollInset(
          // One scroll view: the title scrolls away and the search + chips hide
          // on scroll down and return on any scroll up.
          child: ListenableBuilder(
            listenable: Listenable.merge([_query, _sort]),
            builder: (context, _) {
              final sort = _sort.value;
              final q = _query.value;
              final rows = sortProducts(widget.products, sort)
                  .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
                  .toList();
              return CustomScrollView(
                clipBehavior: Clip.none,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
                    sliver: SliverToBoxAdapter(
                      child: AppLargeTitle(title: tr.rpAllProducts),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: false,
                    floating: true,
                    delegate: AppFloatingHeaderDelegate(
                      background: colors.background,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDims.s4,
                          0,
                          AppDims.s4,
                          AppDims.s2,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppSearchField(
                              controller: _search,
                              hint: tr.rpSearchProducts,
                              debounce: const Duration(milliseconds: 200),
                              onChanged: (q) =>
                                  _query.value = q.trim().toLowerCase(),
                            ),
                            const SizedBox(height: AppDims.s3),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  if (widget.money) ...[
                                    AppFilterChip(
                                      label: tr.rpSortValue,
                                      selected: sort == ProductSort.byValue,
                                      onTap: () =>
                                          _sort.value = ProductSort.byValue,
                                    ),
                                    const SizedBox(width: AppDims.s2),
                                  ],
                                  AppFilterChip(
                                    label: tr.rpSortQty,
                                    selected: sort == ProductSort.byQuantity,
                                    onTap: () =>
                                        _sort.value = ProductSort.byQuantity,
                                  ),
                                  const SizedBox(width: AppDims.s2),
                                  AppFilterChip(
                                    label: tr.rpSlowMovers,
                                    selected: sort == ProductSort.slowMovers,
                                    onTap: () =>
                                        _sort.value = ProductSort.slowMovers,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (sort == ProductSort.slowMovers)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDims.s4,
                          0,
                          AppDims.s4,
                          AppDims.s2,
                        ),
                        child: Text(
                          tr.rpSlowNote,
                          style: Theme.of(context).textTheme.bodySmall!
                              .copyWith(color: colors.textHint),
                        ),
                      ),
                    ),
                  if (rows.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          tr.rpNoProductMatch,
                          style: Theme.of(context).textTheme.bodyMedium!
                              .copyWith(color: colors.textSecondary),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.only(
                        bottom:
                            MediaQuery.viewPaddingOf(context).bottom +
                            AppDims.s6,
                      ),
                      sliver: SliverList.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, i) {
                          final p = rows[i];
                          return _ProductRow(
                            rank: i + 1,
                            product: p,
                            previous: prevById[p.productId],
                            money: widget.money,
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.rank,
    required this.product,
    required this.previous,
    required this.money,
  });

  final int rank;
  final SalesTopProduct product;
  final SalesTopProduct? previous;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final cur = money ? product.grossAmount : product.quantitySold;
    final prev = previous == null
        ? null
        : (money ? previous!.grossAmount : previous!.quantitySold);
    final d = deltaPercent(cur, prev);
    final r = d?.round();
    final up = r == null || r == 0 ? null : r > 0;
    final deltaColor = up == null
        ? colors.textHint
        : (up ? colors.success : colors.danger);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDims.s4, vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              textDirection: TextDirection.ltr,
              style: text.bodySmall!.copyWith(color: colors.textHint),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  tr.rpSold(saleQty(product.quantitySold)),
                  style: text.bodySmall!.copyWith(color: colors.textHint),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppDims.s2),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (money)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    saleNumber(product.grossAmount),
                    style: text.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  r == null
                      ? '—'
                      : '${up == null ? '' : (up ? '▲ ' : '▼ ')}${r.abs()}%',
                  style: text.bodySmall!.copyWith(color: deltaColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
