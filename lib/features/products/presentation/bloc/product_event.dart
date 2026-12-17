part of 'product_bloc.dart';

abstract class ProductEvent extends Equatable {
  const ProductEvent();
}

class OnProductInitial extends ProductEvent {
  final bool force;
  const OnProductInitial({this.force = false});
  @override
  List<Object?> get props => [];
}

/// A local write or a pull touched [ProductBloc.watchedTables]: re-read.
/// [tables]: what changed (empty = unknown, re-read everything).
class OnProductsChanged extends ProductEvent {
  const OnProductsChanged([this.tables = const {}]);
  final Set<String> tables;
  @override
  List<Object?> get props => [tables];
}

/// Pull to refresh: ask the server for changes (see `requestCatalogSync`).
class OnProductsSyncRequested extends ProductEvent {
  const OnProductsSyncRequested();
  @override
  List<Object?> get props => [];
}

class OnProductCategorySelected extends ProductEvent {
  // null = All
  final String? categoryId;
  const OnProductCategorySelected({this.categoryId});
  @override
  List<Object?> get props => [categoryId];
}

/// Search and/or inactive-only query. Results land in
/// [ProductState.queryResults] and never touch the main product list.
/// An empty [search] with [inactiveOnly] false clears the query.
class OnProductQuery extends ProductEvent {
  final String search;
  final bool inactiveOnly;

  /// A re-run because the catalog changed: the results on screen stay until
  /// the new ones arrive (no loading flash, no lost scroll position).
  final bool silent;
  const OnProductQuery({
    this.search = '',
    this.inactiveOnly = false,
    this.silent = false,
  });
  @override
  List<Object?> get props => [search, inactiveOnly, silent];
}

/// Creates a category (locally, outbox) from inside the product form. The
/// new category shows in [ProductState.categories] and is handed back
/// through [completer] (null on failure).
class OnCreateProductCategory extends ProductEvent {
  final String name;
  final Completer<CategoryData?> completer;
  const OnCreateProductCategory({required this.name, required this.completer});
  @override
  List<Object?> get props => [name, completer];
}

class OnLoadMoreProducts extends ProductEvent {
  const OnLoadMoreProducts();
  @override
  List<Object?> get props => [];
}

class OnToggleProductLayout extends ProductEvent {
  const OnToggleProductLayout();
  @override
  List<Object?> get props => [];
}

class OnAddProduct extends ProductEvent {
  final AddProductRequestDto dto;

  /// Raw opening-stock quantity string. Null/empty = no opening stock. It
  /// is a dependent `stock.add` in the same write as the product create.
  final String? openingStock;

  /// Shop the opening stock is recorded against. Required when
  /// [openingStock] is set; ignored otherwise.
  final String? openingShopId;

  /// Dollar pricing of the product (null when the business has it off).
  final FxProductInput? fx;

  const OnAddProduct({
    required this.dto,
    this.openingStock,
    this.openingShopId,
    this.fx,
  });

  @override
  List<Object?> get props => [
    dto,
    openingStock,
    openingShopId,
    fx?.linked,
    fx?.costForeign,
    fx?.marginPct,
  ];
}

/// No category picked: "General" is reused or created in the same write.
class OnAddProductWithAutoCategory extends ProductEvent {
  final AddProductRequestDto dto;

  /// Raw opening-stock quantity string. Null/empty = no opening stock.
  final String? openingStock;

  /// Shop the opening stock is recorded against. Required when
  /// [openingStock] is set; ignored otherwise.
  final String? openingShopId;

  final FxProductInput? fx;

  const OnAddProductWithAutoCategory({
    required this.dto,
    this.openingStock,
    this.openingShopId,
    this.fx,
  });

  @override
  List<Object?> get props => [
    dto,
    openingStock,
    openingShopId,
    fx?.linked,
    fx?.costForeign,
    fx?.marginPct,
  ];
}

class OnUpdateProduct extends ProductEvent {
  final String productId;
  final UpdateProductRequestDto dto;
  final FxProductInput? fx;

  const OnUpdateProduct({required this.productId, required this.dto, this.fx});

  @override
  List<Object?> get props => [
    productId,
    dto,
    fx?.linked,
    fx?.costForeign,
    fx?.marginPct,
  ];
}

class OnDeleteProduct extends ProductEvent {
  final String productId;

  const OnDeleteProduct({required this.productId});

  @override
  List<Object?> get props => [productId];
}

class OnProductsSoldLocally extends ProductEvent {
  final Map<String, num> soldQuantities;

  const OnProductsSoldLocally({required this.soldQuantities});

  @override
  List<Object?> get props => [soldQuantities];
}

class OnProductReset extends ProductEvent {
  const OnProductReset();

  @override
  List<Object?> get props => throw UnimplementedError();
}
