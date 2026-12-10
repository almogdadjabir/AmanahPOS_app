part of 'category_bloc.dart';

enum CategoryProductsStatus { initial, loading, loadingMore, success, failure }

enum CategoryStatus { initial, loading, success, failure }

enum CategorySubmitStatus { idle, loading, success, failure }

class CategoryState extends Equatable {
  final CategoryStatus categoryStatus;
  final CategorySubmitStatus submitStatus;
  final List<CategoryData> categoryList;
  final String? responseError;
  final String? submitError;

  final CategoryProductsStatus productsStatus;
  final List<ProductData> products;
  final int currentPage;
  final int totalPages;
  final String? productsError;

  /// Search text of the open category's product list ('' = none).
  final String productsQuery;

  /// Legacy flags (REST era). Always false: SQLite is the only source.
  final bool isFromCache;
  final bool productsFromCache;

  /// "Waiting to sync" / "Sync failed" markers of the category rows and of
  /// the products of the open category.
  final CatalogSyncMarks syncMarks;
  final CatalogSyncMarks productSyncMarks;

  /// The id of the category the last successful submit created.
  final String? createdId;

  const CategoryState({
    this.createdId,
    this.categoryStatus = CategoryStatus.initial,
    this.submitStatus = CategorySubmitStatus.idle,
    this.categoryList = const [],
    this.responseError,
    this.submitError,
    this.productsStatus = CategoryProductsStatus.initial,
    this.products = const [],
    this.currentPage = 1,
    this.totalPages = 1,
    this.productsError,
    this.productsQuery = '',
    this.isFromCache = false,
    this.productsFromCache = false,
    this.syncMarks = CatalogSyncMarks.none,
    this.productSyncMarks = CatalogSyncMarks.none,
  });

  /// [products] narrowed by [productsQuery] (shared product search rule).
  List<ProductData> get visibleProducts =>
      filterProductsBySearch(products, productsQuery);

  bool get isSearching => productsQuery.trim().isNotEmpty;

  bool get hasMorePages => !productsFromCache && currentPage < totalPages;

  factory CategoryState.initial() => const CategoryState();

  CategoryState copyWith({
    CategoryStatus? categoryStatus,
    CategorySubmitStatus? submitStatus,
    List<CategoryData>? categoryList,
    String? responseError,
    bool clearResponseError = false,
    String? submitError,
    bool clearSubmitError = false,
    CategoryProductsStatus? productsStatus,
    List<ProductData>? products,
    int? currentPage,
    int? totalPages,
    String? productsError,
    bool clearProductsError = false,
    String? productsQuery,
    bool? isFromCache,
    bool? productsFromCache,
    CatalogSyncMarks? syncMarks,
    CatalogSyncMarks? productSyncMarks,
    String? createdId,
  }) {
    return CategoryState(
      createdId: createdId,
      categoryStatus: categoryStatus ?? this.categoryStatus,
      submitStatus: submitStatus ?? this.submitStatus,
      categoryList: categoryList ?? this.categoryList,
      responseError: clearResponseError ? null : responseError,
      submitError: clearSubmitError ? null : submitError,
      productsStatus: productsStatus ?? this.productsStatus,
      products: products ?? this.products,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      productsError: clearProductsError
          ? null
          : productsError ?? this.productsError,
      productsQuery: productsQuery ?? this.productsQuery,
      isFromCache: isFromCache ?? this.isFromCache,
      productsFromCache: productsFromCache ?? this.productsFromCache,
      syncMarks: syncMarks ?? this.syncMarks,
      productSyncMarks: productSyncMarks ?? this.productSyncMarks,
    );
  }

  @override
  List<Object?> get props => [
    categoryStatus,
    submitStatus,
    categoryList,
    responseError,
    submitError,
    productsStatus,
    products,
    currentPage,
    totalPages,
    productsError,
    productsQuery,
    isFromCache,
    productsFromCache,
    syncMarks,
    productSyncMarks,
    createdId,
  ];
}
