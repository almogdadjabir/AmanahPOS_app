import 'package:amana_pos/core/offline/stock_index_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../features/inventory/stock_test_db.dart';

String _day(int plus) =>
    DateTime.now().add(Duration(days: plus)).toIso8601String().substring(0, 10);

void main() {
  late Database db;
  setUp(() async => (_, db) = await openStockDb(5));
  tearDown(() => db.close());

  Future<void> batch(String id, int days, double qty, {String p = 'p1'}) =>
      StockIndexSchema.syncExpiryBatch(db, id, {
        'product': p,
        'shop': 'shop1',
        'expiry_date': _day(days),
        'quantity': '$qty',
      });

  Future<void> stock(double q, {String p = 'p1'}) => db.update(
    'stock',
    {'quantity': q},
    where: 'product_id = ?',
    whereArgs: [p],
  );

  Future<Map<String, double>> shelf() async => {
    for (final r in await db.query('expiry_batches', orderBy: 'id'))
      r['id'] as String: (r['on_hand'] as num).toDouble(),
  };

  test('stock fills the newest batches first', () async {
    await stock(60);
    await batch('old', -3, 6);
    await batch('mid', 5, 24);
    await batch('new', 19, 30);
    expect(await shelf(), {'old': 6, 'mid': 24, 'new': 30});
    await stock(54); // six sold or removed: the oldest
    expect(await shelf(), {'old': 0, 'mid': 24, 'new': 30});
    await stock(40);
    expect(await shelf(), {'old': 0, 'mid': 10, 'new': 30});
    // Never more than the shop holds.
    await stock(0);
    expect((await shelf()).values, everyElement(0));
    await stock(-4);
    expect((await shelf()).values, everyElement(0));
  });

  test('an expired batch that ran out does not come back', () async {
    await batch('old', -3, 6);
    await batch('mid', 5, 24);
    await stock(30);
    await stock(24);
    await stock(100); // restocked without a date
    expect(await shelf(), {'mid': 24, 'old': 0});
    // The server sending the same batch again does not revive it.
    await batch('old', -3, 6);
    expect((await shelf())['old'], 0);
  });

  test('a batch that has not expired comes back with its stock', () async {
    await batch('mid', 5, 24);
    await stock(0);
    expect((await shelf())['mid'], 0);
    await stock(24); // a cancelled sale
    expect((await shelf())['mid'], 24);
  });

  test('a delivery arriving before its stock hides nothing', () async {
    await stock(36);
    await batch('old', -3, 6);
    await batch('mid', 5, 30);
    await batch('new', 30, 12); // its stock has not arrived yet
    expect((await shelf())['old'], 0);
    await stock(48);
    expect(await shelf(), {'mid': 30, 'new': 12, 'old': 6});
  });

  Future<void> queued(String id, {String op = 'remove'}) =>
      db.insert('outbox', {
        'mutation_id': id,
        'entity': 'stock',
        'op': op,
        'entity_id': id,
        'depends_on_entity_id': 'p1',
        'occurred_at': _day(0),
        'payload_json': '{}',
        'status': 'pending',
        'created_at': _day(0),
      });

  Future<void> settle(String id, String status) => db.update(
    'outbox',
    {'status': status},
    where: 'mutation_id = ?',
    whereArgs: [id],
  );

  test('a refused remove gives back only what it wrote off', () async {
    await stock(30);
    await batch('older', -9, 4);
    await batch('old', -3, 6);
    await batch('mid', 5, 20);
    for (final (id, qty, left) in [('r1', 4.0, 26.0), ('r2', 6.0, 20.0)]) {
      await queued(id);
      await StockIndexSchema.writeOffExpired(
        db,
        'p1',
        'shop1',
        qty,
        mutation: id,
      );
      await stock(left);
    }
    await settle('r1', 'done');
    await settle('r2', 'rejected');
    await stock(26);
    expect(await shelf(), {'mid': 20, 'old': 6, 'older': 0});
  });

  test('a refused add brings nothing back', () async {
    await stock(30);
    await batch('old', -3, 6);
    await batch('mid', 5, 24);
    await stock(24);
    await queued('a1', op: 'add');
    await settle('a1', 'rejected');
    await stock(60);
    expect((await shelf())['old'], 0);
  });

  test('removing by hand takes the expired units first', () async {
    await stock(70); // 10 of them have no date
    await batch('old', -3, 6);
    await batch('new', 19, 54);
    await StockIndexSchema.writeOffExpired(db, 'p1', 'shop1', 4, mutation: 'a');
    await stock(66);
    expect(await shelf(), {'new': 54, 'old': 2});
    await StockIndexSchema.writeOffExpired(db, 'p1', 'shop1', 9, mutation: 'b');
    await stock(57);
    expect(await shelf(), {'new': 54, 'old': 0});
    await stock(200);
    expect(await shelf(), {'new': 54, 'old': 0});
  });

  test(
    'a stock change works only on batches that can still hold stock',
    () async {
      final plan = await db.rawQuery(
        'EXPLAIN QUERY PLAN SELECT id FROM expiry_batches WHERE product_id = ? '
        'AND shop_id = ? AND (quantity > written_off OR on_hand > 0)',
        ['p1', 'shop1'],
      );
      expect(plan.map((r) => r['detail']).join(), contains('idx_expiry_shelf'));
    },
  );

  test('another product is not touched', () async {
    await batch('a', 5, 10);
    await batch('b', 5, 10, p: 'p2');
    await stock(3);
    expect(await shelf(), {'a': 3, 'b': 10});
  });

  test('the server batch replaces the temporary one', () async {
    await batch('local:x', 30, 12);
    await batch('srv', 30, 12);
    expect((await shelf()).keys, ['srv']);
  });

  test('a rejected dated add takes its temporary batch with it', () async {
    await db.insert('outbox', {
      'mutation_id': 'm1',
      'entity': 'stock',
      'op': 'add',
      'entity_id': 'x',
      'occurred_at': _day(0),
      'payload_json': '{}',
      'status': 'pending',
      'created_at': _day(0),
    });
    await batch('local:x', 30, 12);
    await db.update('outbox', {'status': 'rejected'});
    expect(await shelf(), isEmpty);
  });

  test('upgrading from v18 works out the shelf', () async {
    await batch('old', -3, 6);
    await batch('new', 19, 30);
    await stock(32);
    await db.execute('UPDATE expiry_batches SET on_hand = 0');
    await StockIndexSchema.upgradeToV19(db);
    expect(await shelf(), {'new': 30, 'old': 2});
  });

  test('the report reads the covering index over on_hand', () async {
    final plan = await db.rawQuery(
      'EXPLAIN QUERY PLAN SELECT SUM(e.on_hand * e.unit_cost) FROM '
      'expiry_batches e WHERE e.shop_id = ? AND e.on_hand > 0 '
      'AND e.active = 1 AND e.expiry_date < ?',
      ['shop1', _day(30)],
    );
    expect(
      plan.map((r) => r['detail']).join(),
      contains('COVERING INDEX idx_expiry_date'),
    );
  });
}
