import 'dart:collection';

/// One fetched page: [rows], the [next] anchor to start the following page
/// from, and whether the data [end]s here.
class PageResult<T> {
  const PageResult(this.rows, this.next, {required this.end});

  final List<T> rows;
  final Object? next;
  final bool end;
}

typedef PageFetch<T> = Future<PageResult<T>> Function(Object? after, int limit);

/// A bounded window over a huge ordered result set.
///
/// Rows are addressed by absolute index. A page is loaded from the anchor
/// (keyset) the previous page left behind, never by OFFSET, so the cost of
/// any page is independent of how many rows the set holds. At most
/// [maxPages] pages are kept; the one farthest from the latest request is
/// evicted and is reloaded from its (tiny) anchor when scrolled back to.
/// [invalidate] keeps the old rows on screen while every page reloads.
class KeysetWindow<T> {
  KeysetWindow({
    required PageFetch<T> fetch,
    required void Function() onChanged,
    this.pageSize = 40,
    this.maxPages = 8,
  }) : _fetch = fetch,
       _onChanged = onChanged;

  final PageFetch<T> _fetch;
  final void Function() _onChanged;
  final int pageSize;
  final int maxPages;

  final LinkedHashMap<int, List<T>> _pages = LinkedHashMap();
  final Map<int, Object?> _anchors = {0: null};
  final Set<int> _stale = {};
  final Set<int> _loading = {};

  /// Pages whose last load failed: not retried by scrolling (that would spin
  /// on a persistent error), only by [invalidate] or a new window.
  final Set<int> _failedPages = {};
  int _generation = 0;
  int _lastPage = 0;
  int? _endPage;
  int _endCount = 0;
  bool _closed = false;
  bool _failed = false;
  bool _firstLoaded = false;

  /// False until page 0 answered once.
  bool get ready => _firstLoaded;
  bool get failed => _failed;
  int get loadedPages => _pages.length;

  /// Rows addressable now: every page with a known start, the last one only
  /// as a placeholder while it has not answered.
  int get itemCount {
    final end = _endPage;
    if (end != null) return end * pageSize + _endCount;
    return _anchors.length * pageSize;
  }

  bool get isEmpty => _firstLoaded && _endPage == 0 && _endCount == 0;

  /// The row at [index], or null while its page loads (a placeholder).
  T? itemAt(int index) {
    final page = index ~/ pageSize;
    _lastPage = page;
    final rows = _pages.remove(page);
    if (rows != null) {
      _pages[page] = rows; // most recently used last
      if (_stale.contains(page)) _request(page);
      final j = index % pageSize;
      return j < rows.length ? rows[j] : null;
    }
    _request(page);
    return null;
  }

  Future<void> loadFirst() => _load(0);

  /// Reload every page in place (the rows stay visible meanwhile).
  void invalidate() {
    if (_closed) return;
    _generation++;
    _failedPages.clear();
    _stale
      ..clear()
      ..addAll(_pages.keys);
    if (_pages.isEmpty) _request(0);
    // The visible pages reload when the list asks for them again.
    _onChanged();
  }

  void close() {
    _closed = true;
    _pages.clear();
    _anchors.clear();
  }

  void _request(int page) {
    if (_closed ||
        _loading.contains(page) ||
        _failedPages.contains(page) ||
        !_anchors.containsKey(page)) {
      return;
    }
    Future.microtask(() => _load(page));
  }

  Future<void> _load(int page) async {
    if (_closed || !_loading.add(page)) return;
    final started = _generation;
    try {
      final r = await _fetch(_anchors[page], pageSize);
      if (_closed) return;
      _failed = false;
      _failedPages.remove(page);
      // An invalidate that came while this read ran keeps the page stale: the
      // read may predate the change.
      if (started == _generation) _stale.remove(page);
      _pages[page] = r.rows;
      if (page == 0) _firstLoaded = true;
      if (r.end) {
        _endPage = page;
        _endCount = r.rows.length;
        _anchors.removeWhere((k, _) => k > page);
        _pages.removeWhere((k, _) => k > page);
      } else {
        if (_endPage != null && page >= _endPage!) _endPage = null;
        final old = _anchors[page + 1];
        _anchors[page + 1] = r.next;
        // The next page was read from another anchor: it may now overlap or
        // skip rows, so it reloads from the new one.
        if (_pages.containsKey(page + 1) && '$old' != '${r.next}') {
          _stale.add(page + 1);
        }
      }
      _evict();
      _onChanged();
    } catch (_) {
      if (_closed) return;
      _failed = true;
      _failedPages.add(page);
      _firstLoaded = true;
      _onChanged();
    } finally {
      _loading.remove(page);
    }
  }

  void _evict() {
    while (_pages.length > maxPages) {
      int? far;
      var d = -1;
      for (final k in _pages.keys) {
        final dist = (k - _lastPage).abs();
        if (dist > d) {
          d = dist;
          far = k;
        }
      }
      _pages.remove(far);
      _stale.remove(far);
    }
  }
}
