/// What the products header says about the list on screen. The number is the
/// size of the VIEW (search / inactive / category), never the whole
/// catalog's while the view is narrower.
enum ProductCountKind {
  /// Nothing to say yet (loading, empty catalog).
  none,

  /// The whole catalog, shown unfiltered.
  total,

  /// A search or category narrowed the list.
  matching,

  /// The inactive filter alone.
  inactive,

  /// The view is empty.
  noMatches,
}

typedef ProductCount = ({ProductCountKind kind, int count, bool partial});

/// [catalogCount] is the unfiltered (or category-filtered) list;
/// [resultCount] the search / inactive results (read when [queryActive]).
/// [hasMore] marks a partially loaded list: its number is shown as "N+",
/// never as a confirmed total.
ProductCount productCountOf({
  required bool queryActive,
  required bool queryLoading,
  required bool hasSearchText,
  required bool inactiveOnly,
  required bool categoryFiltered,
  required int catalogCount,
  required int resultCount,
  bool hasMore = false,
}) {
  if (queryActive) {
    if (queryLoading) {
      return (kind: ProductCountKind.none, count: 0, partial: false);
    }
    if (resultCount == 0) {
      return (kind: ProductCountKind.noMatches, count: 0, partial: false);
    }
    final kind = (inactiveOnly && !hasSearchText && !categoryFiltered)
        ? ProductCountKind.inactive
        : ProductCountKind.matching;
    return (kind: kind, count: resultCount, partial: false);
  }
  if (catalogCount == 0) {
    return (
      kind: categoryFiltered
          ? ProductCountKind.noMatches
          : ProductCountKind.none,
      count: 0,
      partial: false,
    );
  }
  return (
    kind: categoryFiltered ? ProductCountKind.matching : ProductCountKind.total,
    count: catalogCount,
    partial: hasMore,
  );
}
