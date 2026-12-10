import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/category/data/models/responses/category_response_dto.dart';
import 'package:amana_pos/features/category/presentation/bloc/category_bloc.dart';
import 'package:amana_pos/features/category/presentation/category_form_screen.dart';
import 'package:amana_pos/features/category/presentation/widgets/add_products_sheet.dart';
import 'package:amana_pos/features/category/presentation/widgets/category_states.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/product_form_screen.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_swipe_actions.dart';
import 'package:amana_pos/features/products/presentation/widgets/products_states.dart';
import 'package:amana_pos/features/products/presentation/widgets/sliver_product_collection.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CategoryDetailScreen extends StatefulWidget {
  final CategoryData category;

  const CategoryDetailScreen({super.key, required this.category});

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isRequestingMore = false;
  Timer? _loadMoreTimer;

  String? get _categoryId {
    final id = widget.category.id?.trim();
    return id?.isEmpty == true ? null : id;
  }

  @override
  void initState() {
    super.initState();
    // The bloc keeps the query across visits to the same category.
    context.read<CategoryBloc>().add(const OnCategoryProductsSearch(''));
    _loadCategoryProducts();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _loadMoreTimer?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _loadCategoryProducts() {
    final categoryId = _categoryId;
    if (categoryId == null) return;

    context.read<CategoryBloc>().add(
      OnLoadCategoryProducts(categoryId: categoryId),
    );
  }

  Future<void> _refresh() async {
    final bloc = context.read<CategoryBloc>()
      ..add(const OnCategoriesSyncRequested());
    _loadCategoryProducts();
    try {
      // A local re-read (SQLite); an unchanged list emits nothing.
      await bloc.stream
          .firstWhere(
            (s) =>
                s.productsStatus == CategoryProductsStatus.failure ||
                s.productsStatus == CategoryProductsStatus.success,
          )
          .timeout(const Duration(seconds: 1));
    } catch (_) {
      // Timed out: cached products stay on screen.
    }
  }

  void _onScroll() {
    final categoryId = _categoryId;
    if (categoryId == null) return;
    if (!_scrollCtrl.hasClients) return;

    final state = context.read<CategoryBloc>().state;

    if (state.products.isEmpty) return;
    if (!state.hasMorePages) return;
    if (state.productsStatus == CategoryProductsStatus.loading) return;
    if (state.productsStatus == CategoryProductsStatus.loadingMore) return;
    if (_isRequestingMore) return;

    final position = _scrollCtrl.position;
    if (position.pixels < position.maxScrollExtent - 260) return;

    _isRequestingMore = true;

    context.read<CategoryBloc>().add(
      OnLoadMoreCategoryProducts(categoryId: categoryId),
    );

    _loadMoreTimer?.cancel();
    _loadMoreTimer = Timer(const Duration(milliseconds: 500), () {
      _isRequestingMore = false;
    });
  }

  Future<void> _addProducts(CategoryData category) async {
    final newProduct = await showAddProductsSheet(context, category: category);
    if (!newProduct || !mounted) return;
    openProductForm(context, initialCategory: category);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final isRestaurant = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.isRestaurant,
    );
    final canEdit = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canEditCatalog,
    );

    final category =
        context.select<CategoryBloc, CategoryData?>((bloc) {
          for (final item in bloc.state.categoryList) {
            if (item.id == widget.category.id) return item;
          }
          return null;
        }) ??
        widget.category;

    return BlocListener<ProductBloc, ProductState>(
      listenWhen: (prev, curr) => prev.submitStatus != curr.submitStatus,
      listener: (context, state) {
        if (state.submitStatus == ProductSubmitStatus.success) {
          _loadCategoryProducts();
        }
      },
      child: DsPage.pushed(
        title: tr.fbCategoriesTitle,
        showTitle: false,
        // Catalog writes are owner/manager only.
        trailing: canEdit
            ? DsButton.ghost(
                label: tr.edit,
                onPressed: () => openCategoryForm(
                  context,
                  category: category,
                  fromDetail: true,
                ),
              )
            : null,
        dock: canEdit
            ? KitDock(
                icon: PhosphorIconsBold.plus,
                label: tr.caAddProducts,
                onPressed: () => _addProducts(category),
              )
            : null,
        child: BlocBuilder<CategoryBloc, CategoryState>(
          buildWhen: (prev, curr) =>
              prev.productsStatus != curr.productsStatus ||
              prev.products != curr.products ||
              prev.productsQuery != curr.productsQuery ||
              prev.hasMorePages != curr.hasMorePages ||
              prev.productSyncMarks != curr.productSyncMarks ||
              prev.productsFromCache != curr.productsFromCache,
          builder: (context, state) => CustomScrollView(
            clipBehavior: Clip.none,
            controller: _scrollCtrl,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              CupertinoSliverRefreshControl(onRefresh: _refresh),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  ds.space.md,
                  DsPage.contentTop(context),
                  ds.space.md,
                  // The dock's height, when there is one.
                  MediaQuery.paddingOf(context).bottom + ds.space.xl,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: _content(
                    context,
                    state,
                    category,
                    isRestaurant,
                    canEdit,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Slivers (not one Column): the product rows are built lazily.
  List<Widget> _content(
    BuildContext context,
    CategoryState state,
    CategoryData category,
    bool isRestaurant,
    bool canEdit,
  ) {
    final tr = context.tr;
    final ds = context.ds;

    final name = category.name?.trim();
    final description = category.description?.trim();
    final loaded = state.products.length;
    final count =
        category.productCount ??
        (state.productsStatus == CategoryProductsStatus.success &&
                !state.hasMorePages
            ? loaded
            : null);

    final subtitleParts = <String>[
      if (count != null) tr.pcCount('$count'),
      if (description?.isNotEmpty == true) description!,
    ];

    final title = DsLargeTitle(
      title: name?.isNotEmpty == true ? name! : tr.category,
      subtitle: subtitleParts.isEmpty ? null : subtitleParts.join(' · '),
    );

    final loading =
        state.productsStatus == CategoryProductsStatus.initial ||
        state.productsStatus == CategoryProductsStatus.loading;

    Widget? body;
    Widget? search;
    Widget? cacheNote;
    Widget? dataSliver;
    if (loading) {
      body = const CategorySkeleton(rows: 5);
    } else if (state.productsStatus == CategoryProductsStatus.failure &&
        state.products.isEmpty) {
      body = CategoryStateCard(
        icon: PhosphorIconsRegular.wifiSlash,
        tone: CategoryStateTone.danger,
        title: tr.pcErrorTitle,
        body: state.productsError ?? tr.pcErrorBody,
        actionLabel: tr.retry,
        secondaryAction: true,
        onAction: _loadCategoryProducts,
      );
    } else if (state.products.isEmpty) {
      body = KitEmptyCard(
        icon: PhosphorIconsRegular.package,
        title: tr.caEmptyTitle,
        body: canEdit ? tr.caEmptyBody : tr.ctNoProductsBody,
      );
    } else {
      if (state.productsFromCache) {
        cacheNote = Padding(
          padding: EdgeInsets.only(bottom: ds.space.sm),
          child: DsInlineAlert.warning(message: tr.pcShowingSaved),
        );
      }
      search = Padding(
        padding: EdgeInsets.only(bottom: ds.space.xs),
        child: DsSearchField(
          controller: _searchCtrl,
          placeholder: tr.pcSearchHint,
          onChanged: (q) =>
              context.read<CategoryBloc>().add(OnCategoryProductsSearch(q)),
        ),
      );
      final visible = state.visibleProducts;
      if (visible.isEmpty) {
        body = const ProductsNoMatches();
      } else {
        dataSliver = SliverProductCollection(
          products: visible,
          isGrid: false,
          isRestaurant: isRestaurant,
          showCategory: false,
          syncMarks: state.productSyncMarks,
          swipeActions: (p) => productSwipeActions(
            context,
            p,
            isRestaurant: isRestaurant,
            canEditCatalog: canEdit,
          ),
        );
      }
    }

    return [
      SliverToBoxAdapter(child: title),
      if (search != null) SliverToBoxAdapter(child: search),
      if (cacheNote != null) SliverToBoxAdapter(child: cacheNote),
      ?dataSliver,
      if (body != null) SliverToBoxAdapter(child: body),
      if (state.productsStatus == CategoryProductsStatus.loadingMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: ds.space.xl),
            child: const Center(child: DsSpinner()),
          ),
        ),
    ];
  }
}
