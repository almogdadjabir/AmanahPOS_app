import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/presentation/widgets/category_moves.dart';
import 'package:amana_pos/features/pos/domain/product_search.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';

/// "Add to Drinks": pick products from other categories and move them here,
/// or start a new one. Resolves to true when "New product" was chosen.
Future<bool> showAddProductsSheet(
  BuildContext context, {
  required CategoryData category,
  Future<List<ProductData>> Function() load = loadMovableProducts,
  Future<String?> Function(List<String> ids, String categoryId) move =
      moveProducts,
}) async {
  final newProduct = await showDsSheet<bool>(
    context,
    builder: (_) =>
        _AddProductsSheet(category: category, load: load, move: move),
  );
  return newProduct ?? false;
}

class _AddProductsSheet extends StatefulWidget {
  const _AddProductsSheet({
    required this.category,
    required this.load,
    required this.move,
  });

  final CategoryData category;
  final Future<List<ProductData>> Function() load;
  final Future<String?> Function(List<String> ids, String categoryId) move;

  @override
  State<_AddProductsSheet> createState() => _AddProductsSheetState();
}

class _AddProductsSheetState extends State<_AddProductsSheet> {
  final _picked = <String>{};
  List<ProductData>? _products;
  String _query = '';
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var products = const <ProductData>[];
    try {
      products = [
        for (final p in await widget.load())
          if (p.id != null && p.category != widget.category.id) p,
      ];
    } catch (_) {}
    if (mounted) setState(() => _products = products);
  }

  List<ProductData> get _visible {
    // The same search the Sell screen uses (exact code first, Arabic
    // digits folded).
    return searchProducts(_products ?? const <ProductData>[], query: _query);
  }

  Future<void> _move() async {
    final id = widget.category.id;
    if (_moving || id == null || _picked.isEmpty) return;
    final tr = context.tr;
    final navigator = Navigator.of(context);
    setState(() => _moving = true);
    final error = await widget.move(_picked.toList(), id);
    if (!mounted) return;
    if (error == null) {
      navigator.pop(false);
      GlobalSnackBar.show(message: tr.caMoved, isInfo: true);
      return;
    }
    setState(() => _moving = false);
    GlobalSnackBar.show(message: error, isError: true, isAutoDismiss: false);
  }

  /// One product of the white card; the ends carry its corners.
  Widget _row(List<ProductData> visible, int i) {
    final ds = context.ds;
    final tr = context.tr;
    final p = visible[i];
    final category = p.categoryName?.trim() ?? '';
    final corner = Radius.circular(ds.radius.xl);

    return DsClip(
      key: ValueKey(p.id),
      borderRadius: BorderRadius.vertical(
        top: i == 0 ? corner : Radius.zero,
        bottom: i == visible.length - 1 ? corner : Radius.zero,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (i > 0)
            ColoredBox(
              color: ds.color.globalBackgroundElevated,
              child: Padding(
                padding: EdgeInsetsDirectional.only(start: ds.space.md),
                child: const DsDivider(),
              ),
            ),
          Semantics(
            selected: _picked.contains(p.id),
            child: KitRow(
              title: p.name?.trim() ?? '',
              // Similar names differ by code and price; the current category
              // says what moving the product changes.
              subtitle: [
                ?productIdentity(p),
                formatPrice(p.price),
                category.isEmpty ? tr.caNoCategory : tr.caInCategory(category),
              ].join(' · '),
              leading: KitCheck(_picked.contains(p.id)),
              onTap: _moving
                  ? null
                  : () => setState(() {
                      if (!_picked.remove(p.id)) _picked.add(p.id!);
                    }),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final products = _products;
    final visible = _visible;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: KitSheetFrame(
        title: tr.caAddTo(widget.category.name?.trim() ?? ''),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DsSearchField(
              placeholder: tr.caSearch,
              fillColor: ds.color.globalBackgroundElevated,
              onChanged: (q) => setState(() => _query = q),
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: ds.space(8)),
              child: KitText(
                tr.p3MoveNotice,
                size: 13,
                color: ds.color.globalForegroundSecondary,
              ),
            ),
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: ds.space(10)),
                      child: KitCard(
                        children: [
                          KitRow(
                            title: '',
                            onTap: () => Navigator.of(context).pop(true),
                            leading: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: ds.space(6),
                              children: [
                                DsIcon(
                                  PhosphorIconsBold.plus,
                                  size: ds.space(16),
                                  color: ds.brand.brandForegroundPrimary,
                                ),
                                KitText(
                                  tr.caNewProduct,
                                  size: 16,
                                  weight: 600,
                                  color: ds.brand.brandForegroundPrimary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (products == null)
                    const SliverToBoxAdapter(child: Center(child: DsSpinner()))
                  else if (visible.isEmpty)
                    SliverToBoxAdapter(
                      child: KitText(
                        tr.caNothingToAdd,
                        size: 15,
                        align: TextAlign.center,
                        color: ds.color.globalForegroundSecondary,
                      ),
                    )
                  else
                    // Built as it scrolls: a catalog can hold thousands.
                    DecoratedSliver(
                      decoration: kitCardDecoration(context),
                      sliver: SliverList.builder(
                        itemCount: visible.length,
                        itemBuilder: (context, i) => _row(visible, i),
                      ),
                    ),
                ],
              ),
            ),
            if (_picked.isNotEmpty) ...[
              SizedBox(height: ds.space(8)),
              KitSheetButton(
                label: tr.caMoveHere(_picked.length),
                onPressed: _moving ? null : _move,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
