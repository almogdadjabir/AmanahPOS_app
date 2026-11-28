import 'dart:async';

import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/stock_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'stock_test_db.dart';

Future<void> _settle([int ms = 30]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  late StockListStore store;
  late dynamic db;
  setUp(() async {
    final (odb, d) = await openStockDb(400);
    db = d;
    store = StockListStore(db: odb);
  });
  tearDown(() => db.close());

  test('counts and the attention list cover the whole set', () async {
    final c = StockListCubit(store: store, shopId: 'shop1');
    await _settle();
    expect(c.state.counts.all, 400);
    expect(c.state.counts.attention, 40);
    expect(c.state.counts.out, 20);
    expect(c.state.counts.low, 20);
    expect(c.itemCount, 80); // 40 rows + next placeholder page
    // The emptiest first: out of stock rows come before low ones.
    expect(c.itemAt(0)!.needs, 2);
    for (var p = 1; p < 3; p++) {
      c.itemAt(p * 40);
      await _settle();
    }
    expect(c.itemCount, 40);
    expect(c.itemAt(39)!.needs, 1);
    await c.close();
  });

  test('filter All pages lazily and keeps only a few pages', () async {
    final c = StockListCubit(store: store, shopId: 'shop1', maxPages: 3);
    await _settle();
    c.setFilter(StockFilter.all);
    await _settle();
    for (var p = 1; p < 10; p++) {
      c.itemAt(p * 40);
      await _settle();
      expect(c.loadedPages, lessThanOrEqualTo(3));
    }
    expect(c.itemAt(0), isNull); // evicted, reloads on demand
    await c.close();
  });

  test('search is debounced by the field, stale answers are dropped', () async {
    final c = StockListCubit(store: store, shopId: 'shop1');
    await _settle();
    c.setQuery('Item 0001');
    c.setQuery('Item 0002'); // replaces the first before it answers
    await _settle();
    expect(c.state.query, 'Item 0002');
    expect(c.itemAt(0)!.product.name, 'Item 0002');
    c.setQuery('SKU33'); // by SKU prefix
    await _settle();
    expect(c.itemAt(0)!.product.sku, 'SKU33');
    c.setQuery('1000050'); // barcode
    await _settle();
    expect(c.itemAt(0)!.id, 'p50');
    c.setQuery('zzz');
    await _settle();
    expect(c.windowEmpty, isTrue);
    c.setQuery('');
    await _settle();
    expect(c.windowEmpty, isFalse);
    await c.close();
  });

  test('a stock change refreshes counts and rows (debounced)', () async {
    final changes = StreamController<Set<String>>.broadcast(sync: true);
    final c = StockListCubit(
      store: store,
      shopId: 'shop1',
      changes: changes.stream,
      refreshDebounce: const Duration(milliseconds: 10),
    );
    await _settle();
    expect(c.state.counts.attention, 40);
    await db.update(
      'stock',
      {'quantity': 0},
      where: 'product_id = ?',
      whereArgs: ['p1'],
    );
    changes.add({'stock'});
    changes.add({'stock'});
    await _settle(80);
    expect(c.state.counts.attention, 41);
    expect(c.state.counts.out, 21);
    await c.close();
    await changes.close();
  });

  test('closing cancels the subscription', () async {
    final changes = StreamController<Set<String>>.broadcast();
    final c = StockListCubit(
      store: store,
      shopId: 'shop1',
      changes: changes.stream,
    );
    expect(changes.hasListener, isTrue);
    await c.close();
    expect(changes.hasListener, isFalse);
    await changes.close();
  });
}
