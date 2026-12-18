import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/report_analysis.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_links.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/widgets.dart';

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
    this.unsold = const [],
  });

  final List<SalesTopProduct> products;
  final List<SalesTopProduct> previous;
  final bool money;
  final String currency;
  final List<SalesTopProduct> unsold;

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
    final ds = context.ds;
    final prevById = {for (final p in widget.previous) p.productId: p};
    final gutter = EdgeInsets.symmetric(horizontal: ds.space.md);
    return DsPage.pushed(
      title: tr.rpAllProducts,
      showTitle: false,
      // One scroll view: the title scrolls away and the search + chips hide
      // on scroll down and return on any scroll up.
      child: ListenableBuilder(
        listenable: Listenable.merge([_query, _sort]),
        builder: (context, _) {
          final sort = _sort.value;
          final q = _query.value;
          final rows =
              sortProducts(
                    sort == ProductSort.soldNothing
                        ? widget.unsold
                        : widget.products,
                    sort,
                  )
                  .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
                  .toList();
          return CustomScrollView(
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(top: DsPage.contentTop(context)),
                sliver: SliverPadding(
                  padding: gutter,
                  sliver: SliverToBoxAdapter(
                    child: DsLargeTitle(title: tr.rpAllProducts),
                  ),
                ),
              ),
              // Sized by its content, so larger text never clips it.
              SliverFloatingHeader(
                child: ColoredBox(
                  color: ds.color.globalBackgroundBase,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      ds.space.md,
                      0,
                      ds.space.md,
                      ds.space.xs,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: ds.space.sm,
                      children: [
                        DsSearchField(
                          controller: _search,
                          placeholder: tr.rpSearchProducts,
                          onChanged: (q) =>
                              _query.value = q.trim().toLowerCase(),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            spacing: ds.space.xs,
                            children: [
                              if (widget.money)
                                DsChip.common(
                                  tr.rpSortValue,
                                  selected: sort == ProductSort.byValue,
                                  onTap: () =>
                                      _sort.value = ProductSort.byValue,
                                ),
                              DsChip.common(
                                tr.rpSortQty,
                                selected: sort == ProductSort.byQuantity,
                                onTap: () =>
                                    _sort.value = ProductSort.byQuantity,
                              ),
                              DsChip.common(
                                tr.rpSlowMovers,
                                selected: sort == ProductSort.slowMovers,
                                onTap: () =>
                                    _sort.value = ProductSort.slowMovers,
                              ),
                              DsChip.common(
                                tr.rpSoldNothing,
                                selected: sort == ProductSort.soldNothing,
                                onTap: () =>
                                    _sort.value = ProductSort.soldNothing,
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
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    ds.space.md,
                    0,
                    ds.space.md,
                    ds.space.xs,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: DsText.footnote(
                      tr.rpSlowNote,
                      color: ds.color.globalForegroundTertiary,
                    ),
                  ),
                ),
              if (rows.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: DsText.body(
                      sort == ProductSort.soldNothing && q.isEmpty
                          ? tr.rpNothingUnsold
                          : tr.rpNoProductMatch,
                      color: ds.color.globalForegroundSecondary,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.only(
                    bottom:
                        MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
                  ),
                  sliver: SliverList.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, i) {
                      final p = rows[i];
                      return DsPressable(
                        onPressed: () =>
                            openReportProduct(context, p.productId),
                        child: _ProductRow(
                          rank: i + 1,
                          product: p,
                          previous: prevById[p.productId],
                          money:
                              widget.money && sort != ProductSort.soldNothing,
                          unsold: sort == ProductSort.soldNothing,
                          showCost: widget.money,
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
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
    this.unsold = false,
    this.showCost = false,
  });

  /// Products that sold nothing: the line under the name says why it matters
  /// (stock, last sale) instead of "0 sold".
  final bool unsold;
  final bool showCost;
  final int rank;
  final SalesTopProduct product;
  final SalesTopProduct? previous;
  final bool money;

  String _unsoldLine(BuildContext context) {
    final tr = context.tr;
    final days = product.daysSinceSold;
    final qty = product.stockQuantity;
    return [
      days == null ? tr.rpUnsoldNever : tr.rpUnsoldDays(days),
      if (qty == null)
        tr.rpUnsoldNoTrack
      else if (qty <= 0)
        tr.rpUnsoldOut
      else
        tr.rpUnsoldStock(saleQty(qty)),
      if (showCost && product.stockCostValue != null)
        tr.rpUnsoldValue(saleNumber(product.stockCostValue!)),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final cur = money ? product.grossAmount : product.quantitySold;
    final prev = previous == null
        ? null
        : (money ? previous!.grossAmount : previous!.quantitySold);
    final d = deltaPercent(cur, prev);
    final r = d?.round();
    final up = r == null || r == 0 ? null : r > 0;
    final deltaColor = up == null
        ? ds.color.globalForegroundTertiary
        : (up
              ? ds.color.systemPositiveForegroundPrimary
              : ds.color.systemNegativeForegroundPrimary);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space.md,
        vertical: ds.space.xs,
      ),
      child: Row(
        spacing: ds.space.xs,
        children: [
          SizedBox(
            width: ds.space(28),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: DsText.footnote(
                '$rank',
                color: ds.color.globalForegroundTertiary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DsText.callout(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                DsText.footnote(
                  unsold
                      ? _unsoldLine(context)
                      : tr.rpSold(saleQty(product.quantitySold)),
                  color: ds.color.globalForegroundTertiary,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (money)
                DsAmount(
                  value: saleNumber(product.grossAmount),
                  size: DsAmountSize.body,
                  singleLine: true,
                ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: DsText.footnote(
                  r == null
                      ? '—'
                      : '${up == null ? '' : (up ? '▲ ' : '▼ ')}${r.abs()}%',
                  color: deltaColor,
                ),
              ),
            ],
          ),
          DsIcon(
            PhosphorIconsRegular.caretRight,
            size: 14,
            color: ds.color.globalForegroundDisabled,
            mirrorInRtl: true,
          ),
        ],
      ),
    );
  }
}
