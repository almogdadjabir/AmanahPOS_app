import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/sync/catalog_sync_marks.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/core/sync/outbox/outbox_store.dart';
import 'package:amana_pos/core/sync/sync_schema.dart';
import 'package:amana_pos/core/sync/sync_scope.dart';
import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/features/customers/data/repository_impl/customer_repo_impl.dart';
import 'package:amana_pos/features/customers/domain/customer_service.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_history.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';

/// What one customer bought, as far as this phone knows.
class CustomerPurchases {
  const CustomerPurchases(this.sales);

  static const none = CustomerPurchases([]);

  /// Newest first. Cancelled and server-rejected sales are left out.
  final List<SaleHistoryItem> sales;

  /// Sale totals minus returns.
  double get bought =>
      sales.fold(0, (sum, s) => sum + (s.total - s.refundedTotal));

  DateTime? get lastVisit => sales.isEmpty ? null : sales.first.createdAt;
}

/// Live reads for the customer page and form, straight from the local tables.
class CustomerProfileReader {
  CustomerProfileReader({
    required OfflineDb db,
    required DbChangeNotifier notifier,
    required OutboxStore outbox,
    String? Function()? tenantId,
    Future<void> Function()? syncNow,
  }) : _db = db,
       _notifier = notifier,
       _outbox = outbox,
       _syncNow = syncNow,
       _history = LocalSalesHistory(db: db, tenantId: tenantId);

  final OfflineDb _db;
  final DbChangeNotifier _notifier;
  final OutboxStore _outbox;
  final Future<void> Function()? _syncNow;
  final LocalSalesHistory _history;

  Future<CustomerData?> customer(String id) async {
    final db = await _db.database;
    final marks = await CatalogSyncMarks.load(
      db,
      CustomerService.entity,
      scope: SyncScope.current,
    );
    final rows = await db.query(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : CustomerRepoImpl.fromRow(rows.first, marks);
  }

  Stream<CustomerData?> watchCustomer(String id) => _notifier.watch(
    tables: const {'customers', SyncTables.outbox},
    query: () => customer(id),
  );

  Future<CustomerPurchases> purchases(String id) async =>
      CustomerPurchases(await _history.forCustomer(id));

  Stream<CustomerPurchases> watchPurchases(String id) => _notifier.watch(
    tables: const {'sales', 'sale_items', 'sale_refunds', 'sale_payments'},
    query: () => purchases(id),
  );

  /// One sale with everything its detail screen shows.
  Future<SaleHistoryItem?> sale(String id) => _history.byId(id);

  /// Another customer already saved with this number, or null.
  Future<CustomerData?> withPhone(String phone, {String? excludeId}) async {
    final wanted = whatsappNumber(phone);
    if (wanted.length < 11) return null;
    final db = await _db.database;
    final rows = await db.query('customers', columns: ['id', 'phone']);
    for (final r in rows) {
      final id = r['id'] as String;
      if (id == excludeId) continue;
      if (whatsappNumber('${r['phone'] ?? ''}') == wanted) return customer(id);
    }
    return null;
  }

  /// Puts this customer's refused changes back in the queue and sends them.
  Future<void> retrySync(String id) async {
    final db = await _db.database;
    final scope = SyncScope.current;
    final rows = await db.query(
      SyncTables.outbox,
      columns: ['mutation_id'],
      where:
          "entity = ? AND entity_id = ? AND status = 'rejected'"
          '${scope == null ? '' : ' AND scope = ?'}',
      whereArgs: [CustomerService.entity, id, ?scope],
      orderBy: 'seq ASC',
    );
    for (final r in rows) {
      await _outbox.retryRejected(r['mutation_id'] as String);
    }
    _notifier.notify(const {SyncTables.outbox, 'customers'});
    await _syncNow?.call();
  }
}
