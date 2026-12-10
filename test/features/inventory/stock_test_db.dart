import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// In-memory database with the real schema and [n] tracked products in
/// shop `shop1`: every 10th is low (3, min 10), every 20th out (0). With
/// [categorised], every 4th is in category `c1` (Drinks); `c2` has none.
Future<(OfflineDb, Database)> openStockDb(
  int n, {
  bool categorised = false,
}) async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      singleInstance: false,
      version: OfflineDb.schemaVersion,
      onConfigure: OfflineDb.onConfigure,
      onCreate: OfflineDb.onCreate,
    ),
  );
  final b = db.batch();
  for (final (id, name) in [
    if (categorised) ...[('c1', 'Drinks'), ('c2', 'Empty')],
  ]) {
    b.insert('categories', {
      'id': id,
      'name': name,
      'json': '{"id":"$id","name":"$name","is_active":true}',
    });
  }
  for (var i = 1; i <= n; i++) {
    final id = 'p$i';
    final name = 'Item ${i.toString().padLeft(4, '0')}';
    b.insert('products', {
      'id': id,
      'category_id': categorised && i % 4 == 0 ? 'c1' : null,
      'name': name,
      'sku': 'SKU$i',
      'barcode': '${1000000 + i}',
      'price': '1.00',
      'stock_level': 0,
      'json':
          '{"id":"$id","name":"$name","sku":"SKU$i","track_inventory":true,'
          '"min_stock_level":10}',
      'track_inventory': 1,
      'is_active': 1,
      'min_level': 10,
    });
    final qty = i % 20 == 0 ? 0 : (i % 10 == 0 ? 3 : 50);
    b.insert('stock', {
      'id': 's$i',
      'product_id': id,
      'shop_id': 'shop1',
      'quantity': qty,
      'base_quantity': '$qty',
      'json': '{}',
    });
  }
  await b.commit(noResult: true);
  return (OfflineDb.forTesting(db), db);
}
