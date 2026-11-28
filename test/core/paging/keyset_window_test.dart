import 'dart:async';

import 'package:amana_pos/core/paging/keyset_window.dart';
import 'package:flutter_test/flutter_test.dart';

/// 1000 integers, keyset anchor = last value.
Future<PageResult<int>> _fetch(Object? after, int limit) async {
  final start = (after as int?) ?? 0;
  final rows = [for (var i = start; i < start + limit && i < 1000; i++) i];
  return PageResult(
    rows,
    rows.isEmpty ? null : rows.last + 1,
    end: rows.length < limit,
  );
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  test('loads page 0, then pages on demand, and finds the end', () async {
    var changes = 0;
    final w = KeysetWindow<int>(
      fetch: _fetch,
      onChanged: () => changes++,
      pageSize: 40,
    );
    await w.loadFirst();
    expect(w.ready, isTrue);
    expect(w.itemAt(0), 0);
    expect(w.itemAt(39), 39);
    expect(w.itemCount, 80); // next page is a placeholder
    expect(w.itemAt(40), isNull);
    await _settle();
    expect(w.itemAt(40), 40);
    for (var p = 2; p <= 25; p++) {
      w.itemAt(p * 40);
      await _settle();
    }
    expect(w.itemCount, 1000);
    expect(w.itemAt(999), 999);
    expect(changes, greaterThan(20));
    w.close();
  });

  test('memory stays bounded while scrolling a long list', () async {
    final w = KeysetWindow<int>(
      fetch: _fetch,
      onChanged: () {},
      pageSize: 40,
      maxPages: 5,
    );
    await w.loadFirst();
    for (var p = 1; p < 25; p++) {
      w.itemAt(p * 40);
      await _settle();
      expect(w.loadedPages, lessThanOrEqualTo(5));
    }
    // An evicted page is a placeholder, then reloads from its anchor.
    expect(w.itemAt(0), isNull);
    await _settle();
    expect(w.itemAt(0), 0);
    expect(w.loadedPages, lessThanOrEqualTo(5));
    w.close();
  });

  test('invalidate keeps the old rows and reloads them', () async {
    var version = 0;
    Future<PageResult<int>> fetch(Object? a, int l) async {
      final r = await _fetch(a, l);
      return PageResult(
        [for (final x in r.rows) x + version],
        r.next,
        end: r.end,
      );
    }

    final w = KeysetWindow<int>(fetch: fetch, onChanged: () {}, pageSize: 40);
    await w.loadFirst();
    version = 1000;
    w.invalidate();
    expect(w.itemAt(0), 0); // old row still shown
    await _settle();
    expect(w.itemAt(0), 1000);
    w.close();
  });

  test('a closed window ignores late answers', () async {
    final gate = Completer<PageResult<int>>();
    var changes = 0;
    final w = KeysetWindow<int>(
      fetch: (_, _) => gate.future,
      onChanged: () => changes++,
    );
    final f = w.loadFirst();
    w.close();
    gate.complete(const PageResult([1], null, end: true));
    await f;
    expect(changes, 0);
    expect(w.itemAt(0), isNull);
  });

  test('an empty set is reported as empty', () async {
    final w = KeysetWindow<int>(
      fetch: (_, _) async => const PageResult([], null, end: true),
      onChanged: () {},
    );
    await w.loadFirst();
    expect(w.isEmpty, isTrue);
    expect(w.itemCount, 0);
  });
}
