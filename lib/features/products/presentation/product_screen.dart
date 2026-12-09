import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/nav_shell.dart';
import 'package:amana_pos/features/products/presentation/bloc/product_bloc.dart';
import 'package:amana_pos/features/products/presentation/product_form_screen.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_swipe_actions.dart';
import 'package:amana_pos/features/products/presentation/widgets/products_filter_bar.dart';
import 'package:amana_pos/features/products/presentation/widgets/products_states.dart';
import 'package:amana_pos/features/products/presentation/widgets/sliver_product_collection.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProductsScreen extends StatefulWidget {
  final bool isWithAppbar;
  const ProductsScreen({super.key, this.isWithAppbar = false});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  ScrollController? _scrollCtrl;
  final ScrollController _pushedCtrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();

  Timer? _searchDebounce;
  Timer? _loadMoreDebounce;
  bool _initialized = false;
  bool _isRequestingMore = false;

  bool _inactiveOn = false;

  bool get _queryActive => _searchCtrl.text.trim().isNotEmpty || _inactiveOn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<ProductBloc>().add(const OnProductInitial());
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _loadMoreDebounce?.cancel();
    _scrollCtrl?.removeListener(_onScroll);
    _pushedCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---- loading -----------------------------------------------------------

  /// The page owns the scroll controller (its title fades into the bar as the
  /// large title scrolls away); load-more listens to the same one.
  void _bindScroll(ScrollController controller) {
    if (identical(_scrollCtrl, controller)) return;
    _scrollCtrl?.removeListener(_onScroll);
    _scrollCtrl = controller..addListener(_onScroll);
  }

  void _onScroll() {
    final ctrl = _scrollCtrl;
    if (ctrl == null || !ctrl.hasClients) return;
    if (_queryActive) return;

    final state = context.read<ProductBloc>().state;
    if (state.products.isEmpty || !state.hasMorePages) return;
    if (state.productStatus == ProductStatus.loading ||
        state.productStatus == ProductStatus.loadingMore) {
      return;
    }
    if (_isRequestingMore) return;

    final position = ctrl.position;
    if (position.pixels < position.maxScrollExtent - 260) return;

    _isRequestingMore = true;
    context.read<ProductBloc>().add(const OnLoadMoreProducts());

    _loadMoreDebounce?.cancel();
    _loadMoreDebounce = Timer(const Duration(milliseconds: 500), () {
      _isRequestingMore = false;
    });
  }

  Future<void> _refresh() async {
    HapticFeedback.selectionClick();
    final bloc = context.read<ProductBloc>()
      ..add(const OnProductInitial(force: true))
      ..add(const OnProductsSyncRequested());
    _dispatchQuery();
    // A local re-read (SQLite); an unchanged list emits nothing, so wait
    // briefly at most.
    await bloc.stream
        .firstWhere((s) => s.productStatus != ProductStatus.loading)
        .timeout(const Duration(seconds: 1), onTimeout: () => bloc.state);
  }

  // ---- query + filters ---------------------------------------------------

  void _dispatchQuery() {
    context.read<ProductBloc>().add(
      OnProductQuery(search: _searchCtrl.text, inactiveOnly: _inactiveOn),
    );
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), _dispatchQuery);
  }

  void _toggleInactive() {
    setState(() => _inactiveOn = !_inactiveOn);
    _dispatchQuery();
  }

  Future<void> _pickCategory() async {
    final bloc = context.read<ProductBloc>();
    final picked = await showProductCategorySheet(
      context,
      categories: bloc.state.categories,
      selectedId: bloc.state.selectedCategoryId,
    );
    if (picked == null || !mounted) return;
    bloc.add(
      OnProductCategorySelected(categoryId: picked.isEmpty ? null : picked),
    );
  }

  Future<void> _scan() async {
    final code = await Navigator.of(
      context,
    ).pushNamed<String>(RouteStrings.barcodeScannerScreen);
    if (!mounted || code == null || code.trim().isEmpty) return;
    _searchCtrl.text = code.trim();
    _searchCtrl.selection = TextSelection.collapsed(
      offset: _searchCtrl.text.length,
    );
    setState(() {});
    _searchDebounce?.cancel();
    _dispatchQuery();
  }

  // ---- derived -----------------------------------------------------------

  ProductsFilterState _filters(ProductState state) {
    String? categoryName;
    final selected = state.selectedCategoryId;
    if (selected != null) {
      for (final c in state.categories) {
        if (c.id == selected) {
          final n = c.name?.trim();
          categoryName = (n != null && n.isNotEmpty) ? n : context.tr.category;
          break;
        }
      }
      categoryName ??= context.tr.category;
    }

    return ProductsFilterState(
      categoryName: categoryName,
      inactiveOn: _inactiveOn,
    );
  }

  // ---- build -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final isRestaurant = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.isRestaurant,
    );
    final canEditCatalog = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canEditCatalog,
    );
    final viewBottom = MediaQuery.viewPaddingOf(context).bottom;
    final bottomInset = widget.isWithAppbar
        ? viewBottom + ds.space.xl
        : NavShell.contentHeight + viewBottom + ds.space.lg;

    final actions = _PageActions(
      onAdd: canEditCatalog ? () => openProductForm(context) : null,
    );

    Widget body(BuildContext context, ScrollController controller) {
      _bindScroll(controller);
      return BlocBuilder<ProductBloc, ProductState>(
        buildWhen: (prev, curr) =>
            prev.productStatus != curr.productStatus ||
            prev.products != curr.products ||
            prev.categories != curr.categories ||
            prev.selectedCategoryId != curr.selectedCategoryId ||
            prev.isGrid != curr.isGrid ||
            prev.hasMorePages != curr.hasMorePages ||
            prev.queryStatus != curr.queryStatus ||
            prev.queryResults != curr.queryResults ||
            prev.syncMarks != curr.syncMarks,
        builder: (context, state) => _body(
          context,
          state,
          isRestaurant,
          bottomInset,
          canEditCatalog,
          controller,
        ),
      );
    }

    if (widget.isWithAppbar) {
      // Pushed from another screen: back button, large title in the content.
      return DsPage.pushed(
        title: tr.navProducts,
        showTitle: false,
        trailing: actions,
        child: Builder(builder: (context) => body(context, _pushedCtrl)),
      );
    }
    return DsPage.tab(
      title: tr.navProducts,
      trailing: actions,
      bodyBuilder: body,
    );
  }

  Widget _body(
    BuildContext context,
    ProductState state,
    bool isRestaurant,
    double bottomInset,
    bool canEditCatalog,
    ScrollController controller,
  ) {
    final tr = context.tr;
    final ds = context.ds;
    final filtersActive = _inactiveOn || state.selectedCategoryId != null;

    final queryLoading =
        _queryActive && state.queryStatus == ProductQueryStatus.loading;
    final initialLoading =
        !_queryActive &&
        state.products.isEmpty &&
        (state.productStatus == ProductStatus.initial ||
            state.productStatus == ProductStatus.loading);
    final failed =
        !_queryActive &&
        state.products.isEmpty &&
        state.productStatus == ProductStatus.failure;
    final catalogEmpty =
        !_queryActive &&
        state.products.isEmpty &&
        state.productStatus == ProductStatus.success &&
        !filtersActive;

    final visible = _queryActive ? state.queryResults : state.products;
    final loadingMore = state.productStatus == ProductStatus.loadingMore;

    // Box states (skeleton / error / empty) or, for the data, a lazy sliver
    // (thousands of rows must not all be built).
    Widget? content;
    Widget? sliverContent;
    if (initialLoading || queryLoading) {
      content = ProductsSkeleton(grid: state.isGrid);
    } else if (failed) {
      content = ProductsStateCard(
        icon: PhosphorIconsRegular.wifiSlash,
        tone: ProductsStateTone.danger,
        title: tr.pcErrorTitle,
        body: state.responseError ?? tr.pcErrorBody,
        actionLabel: tr.retry,
        onAction: () => context.read<ProductBloc>().add(
          const OnProductInitial(force: true),
        ),
      );
    } else if (catalogEmpty) {
      content = ProductsStateCard(
        icon: PhosphorIconsRegular.package,
        title: tr.noProductsYet,
        body: tr.pcEmptyBody,
        actionLabel: canEditCatalog ? tr.pcAddProduct : null,
        onAction: canEditCatalog ? () => openProductForm(context) : null,
      );
    } else if (visible.isEmpty) {
      content = const ProductsNoMatches();
    } else {
      sliverContent = SliverProductCollection(
        products: visible,
        isGrid: state.isGrid,
        isRestaurant: isRestaurant,
        syncMarks: state.syncMarks,
        swipeActions: (p) => productSwipeActions(
          context,
          p,
          isRestaurant: isRestaurant,
          canEditCatalog: canEditCatalog,
          onDeleted: () {
            if (_queryActive) _dispatchQuery();
          },
        ),
      );
    }

    final showControls = !catalogEmpty && !failed;
    final subtitle = (state.products.isEmpty || catalogEmpty)
        ? null
        : tr.pcCount(
            state.hasMorePages
                ? '${state.products.length}+'
                : '${state.products.length}',
          );

    return CustomScrollView(
      clipBehavior: Clip.none,
      controller: controller,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: _refresh),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            MediaQuery.paddingOf(context).top,
            ds.space.md,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: DsLargeTitle(title: tr.navProducts, subtitle: subtitle),
          ),
        ),
        if (showControls) ...[
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: ds.space.md),
            sliver: SliverToBoxAdapter(
              child: DsSearchField(
                controller: _searchCtrl,
                placeholder: tr.pcSearchHint,
                onChanged: _onSearchChanged,
                onSubmitted: (_) {
                  _searchDebounce?.cancel();
                  _dispatchQuery();
                },
                trailing: DsButton.ghost(
                  icon: PhosphorIconsRegular.scan,
                  semanticLabel: tr.pcSearchHint,
                  onPressed: _scan,
                ),
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: false,
            floating: true,
            delegate: ProductsFilterHeaderDelegate(
              background: ds.color.globalBackgroundBase,
              child: ProductsFilterBar(
                filters: _filters(state),
                onCategory: _pickCategory,
                onInactive: _toggleInactive,
              ),
            ),
          ),
        ],
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            showControls ? ds.space.xs2 : ds.space.xs,
            ds.space.md,
            loadingMore ? 0 : bottomInset,
          ),
          sliver: sliverContent ?? SliverToBoxAdapter(child: content),
        ),
        if (loadingMore)
          SliverPadding(
            padding: EdgeInsets.only(bottom: bottomInset),
            sliver: SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: ds.space.xl),
                child: const Center(child: DsSpinner()),
              ),
            ),
          ),
      ],
    );
  }
}

/// Trailing actions of the page bar: layout toggle and (owners/managers) add.
class _PageActions extends StatelessWidget {
  /// Null hides the add button (cashier).
  final VoidCallback? onAdd;

  const _PageActions({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BlocSelector<ProductBloc, ProductState, bool>(
          selector: (s) => s.isGrid,
          builder: (context, isGrid) => DsButton.neutral(
            icon: isGrid
                ? PhosphorIconsRegular.list
                : PhosphorIconsRegular.squaresFour,
            semanticLabel: context.tr.navProducts,
            size: DsButtonSize.md,
            isElevated: true,
            onPressed: () {
              HapticFeedback.selectionClick();
              context.read<ProductBloc>().add(const OnToggleProductLayout());
            },
          ),
        ),
        if (onAdd != null) ...[
          DsGap.h(ds.space.xs),
          DsButton.primary(
            key: const ValueKey('products-add'),
            icon: PhosphorIconsBold.plus,
            semanticLabel: context.tr.pcAddProduct,
            size: DsButtonSize.md,
            onPressed: onAdd,
          ),
        ],
      ],
    );
  }
}
