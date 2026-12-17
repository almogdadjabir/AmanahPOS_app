import 'package:amana_pos/features/products/domain/product_count.dart';
import 'package:flutter_test/flutter_test.dart';

ProductCount _c({
  bool queryActive = false,
  bool queryLoading = false,
  bool hasSearchText = false,
  bool inactiveOnly = false,
  bool categoryFiltered = false,
  int catalog = 1901,
  int results = 0,
  bool hasMore = false,
}) => productCountOf(
  queryActive: queryActive,
  queryLoading: queryLoading,
  hasSearchText: hasSearchText,
  inactiveOnly: inactiveOnly,
  categoryFiltered: categoryFiltered,
  catalogCount: catalog,
  resultCount: results,
  hasMore: hasMore,
);

void main() {
  test('unfiltered shows the catalog total', () {
    expect(_c().kind, ProductCountKind.total);
    expect(_c().count, 1901);
  });

  test('a search that finds nothing is "no matches", not 1,901', () {
    final r = _c(queryActive: true, hasSearchText: true, results: 0);
    expect(r.kind, ProductCountKind.noMatches);
    expect(r.count, 0);
  });

  test('a search shows its own count', () {
    final r = _c(queryActive: true, hasSearchText: true, results: 24);
    expect((r.kind, r.count), (ProductCountKind.matching, 24));
  });

  test('the inactive filter alone says inactive; with a search, matching', () {
    expect(
      _c(queryActive: true, inactiveOnly: true, results: 8).kind,
      ProductCountKind.inactive,
    );
    expect(
      _c(
        queryActive: true,
        inactiveOnly: true,
        hasSearchText: true,
        results: 2,
      ).kind,
      ProductCountKind.matching,
    );
  });

  test('inactive with none is no matches', () {
    expect(
      _c(queryActive: true, inactiveOnly: true, results: 0).kind,
      ProductCountKind.noMatches,
    );
  });

  test('while the query loads nothing is claimed', () {
    expect(
      _c(queryActive: true, queryLoading: true).kind,
      ProductCountKind.none,
    );
  });

  test('a partially loaded list is flagged partial', () {
    expect(_c(hasMore: true).partial, isTrue);
  });

  test('a category with no products is no matches; empty catalog is none', () {
    expect(
      _c(categoryFiltered: true, catalog: 0).kind,
      ProductCountKind.noMatches,
    );
    expect(_c(catalog: 0).kind, ProductCountKind.none);
  });
}
