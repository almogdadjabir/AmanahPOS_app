import 'dart:convert';
import 'package:sqflite/sqflite.dart';

import '../../../../core/offline/offline_db.dart';
import '../../../../core/time/business_day.dart';
import '../../../../utilities/ascii_digits.dart';
import '../../../pos/data/local/sale_local_store.dart';
import '../models/sale_history_item.dart';

/// Sales history straight from the local `sales` tables (sync engine on).
///
/// Newest first by `(occurred_at, id)` with keyset paging behind the
/// existing page-number interface: the last key of each page is remembered
/// per filter set, so page N+1 seeks instead of skipping rows; an unknown
/// page (filters changed, or a jump) falls back to OFFSET once.
///
/// Every local sale is listed, pulled ones from other devices too. A sale
/// still waiting to sync is flagged `isOfflinePending`; one the server
/// rejected shows as `failed` ("Sync failed") with its reason. Date filters
/// are business-timezone days, the same days the dashboard uses.
class LocalSalesHistory {
  LocalSalesHistory({required OfflineDb db, String? Function()? tenantId})
    : _db = db,
      _tenantId = tenantId ?? _noTenant;

  final OfflineDb _db;

  /// Active business (tenant) id; only its shops' sales are visible.
  final String? Function() _tenantId;

  static String? _noTenant() => null;

  /// filterKey -> page -> last (occurred_at, id) of that page.
  final Map<String, Map<int, (String, String)>> _keys = {};

  Future<SalesHistoryPage> page({
    required int page,
    int pageSize = 20,
    String? search,
    String? shopId,
    String? status,
    String? paymentMethod,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool onlyUnsynced = false,
    String? timezone,
  }) async {
    final db = await _db.database;
    final visible = SaleLocalStore.visibleShopSql('shop_id', _tenantId());
    final where = <String>[visible.sql];
    final args = <Object?>[...visible.args];

    if (shopId != null && shopId.isNotEmpty) {
      where.add('shop_id = ?');
      args.add(shopId);
    }
    if (status != null && status.isNotEmpty) {
      // Like the legacy list: a server status filter only matches sales the
      // server has. Pending and rejected sales show under "All" (and the
      // unsynced filter) only, so a rejected sale is never "Completed".
      where.add("sync_state = 'synced' AND status = ?");
      args.add(status);
    }
    if (paymentMethod != null && paymentMethod.isNotEmpty) {
      // A split sale belongs to every method it was paid with: Reports counts
      // it there, so the list behind that row must show it too.
      where.add(
        '(payment_method = ? OR (payment_method = \'split\' AND EXISTS ('
        'SELECT 1 FROM sale_payments p '
        'WHERE p.sale_id = sales.id AND p.method = ?)))',
      );
      args
        ..add(paymentMethod)
        ..add(paymentMethod);
    }
    if (onlyUnsynced) where.add("sync_state != 'synced'");
    if (dateFrom != null) {
      where.add('occurred_at >= ?');
      args.add(BusinessDay.fromDate(dateFrom).utcTextRange(timezone).start);
    }
    if (dateTo != null) {
      where.add('occurred_at < ?');
      args.add(BusinessDay.fromDate(dateTo).utcTextRange(timezone).end);
    }
    final q = asciiDigits(search?.trim() ?? '');
    if (q.isNotEmpty) {
      // One box finds a sale by its receipt (server or local), by the
      // customer's name, or by the customer's phone (any formatting).
      String esc(String v) =>
          '%${v.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}')}%';
      final like = esc(q);
      final clauses = <String>[
        "COALESCE(receipt_number, '') LIKE ? ESCAPE '\\'",
        "COALESCE(local_receipt_number, '') LIKE ? ESCAPE '\\'",
        "customer_id IN (SELECT id FROM customers "
            "WHERE COALESCE(name, '') LIKE ? ESCAPE '\\'",
      ];
      args
        ..add(like)
        ..add(like)
        ..add(like);
      final tail = phoneTail(q);
      if (tail != null) {
        // Stored phones may carry +, spaces, dashes or a country code.
        clauses[2] +=
            " OR REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(COALESCE(phone, ''), "
            "' ', ''), '-', ''), '+', ''), '(', ''), ')', '') "
            "LIKE ? ESCAPE '\\'";
        args.add(esc(tail));
      }
      clauses[2] += ')';
      where.add('(${clauses.join(' OR ')})');
    }

    final filterSql = where.join(' AND ');
    final filterKey = '$filterSql|${args.join('|')}|$pageSize';
    final keys = _keys.putIfAbsent(filterKey, () => {});

    final total = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM sales WHERE $filterSql', args),
    )!;

    final prevKey = page > 1 ? keys[page - 1] : null;
    final List<Map<String, Object?>> rows;
    if (page <= 1 || prevKey != null) {
      rows = await db.rawQuery(
        'SELECT * FROM sales WHERE $filterSql'
        '${prevKey == null ? '' : ' AND (occurred_at < ? OR (occurred_at = ? AND id < ?))'}'
        ' ORDER BY occurred_at DESC, id DESC LIMIT ?',
        [
          ...args,
          if (prevKey != null) ...[prevKey.$1, prevKey.$1, prevKey.$2],
          pageSize + 1,
        ],
      );
    } else {
      rows = await db.rawQuery(
        'SELECT * FROM sales WHERE $filterSql'
        ' ORDER BY occurred_at DESC, id DESC LIMIT ? OFFSET ?',
        [...args, pageSize + 1, (page - 1) * pageSize],
      );
    }

    final hasMore = rows.length > pageSize;
    final pageRows = hasMore ? rows.sublist(0, pageSize) : rows;
    if (pageRows.isNotEmpty) {
      final last = pageRows.last;
      keys[page] = (last['occurred_at'] as String, last['id'] as String);
    }

    final ids = [for (final r in pageRows) r['id'] as String];
    final lines = await _lines(db, ids);
    final refunds = await _refunds(db, ids);
    final names = await _customerNames(db, pageRows);
    return SalesHistoryPage(
      items: [
        for (final r in pageRows)
          _item(
            r,
            lines[r['id']] ?? const [],
            refunds[r['id']] ?? const [],
            const [],
            names[r['customer_id']],
          ),
      ],
      hasMore: hasMore,
      totalCount: total,
    );
  }

  Future<Map<String, List<Map<String, Object?>>>> _lines(
    Database db,
    List<String> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final rows = await db.query(
      'sale_items',
      where: 'sale_id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'sale_id, position ASC',
    );
    final units = await _productUnits(db, {
      for (final r in rows)
        if (r['product_id'] case final String id) id,
    });
    final out = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      final r = {...row, 'product_unit': units[row['product_id']]};
      (out[r['sale_id'] as String] ??= []).add(r);
    }
    return out;
  }

  /// Unit per product from the local catalog: lines pulled from another
  /// device carry no snapshot.
  Future<Map<String, String>> _productUnits(
    Database db,
    Set<String> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final rows = await db.query(
      'products',
      columns: ['id', 'json'],
      where: 'id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids.toList(),
    );
    return {for (final r in rows) r['id'] as String: _unit(r['json'])};
  }

  /// Every sale of one customer that counts (not cancelled, not rejected),
  /// newest first.
  Future<List<SaleHistoryItem>> forCustomer(String customerId) async {
    final db = await _db.database;
    final visible = SaleLocalStore.visibleShopSql('shop_id', _tenantId());
    final rows = await db.rawQuery(
      'SELECT * FROM sales WHERE ${visible.sql} AND customer_id = ? '
      "AND status != 'cancelled' AND sync_state != 'rejected' "
      'ORDER BY occurred_at DESC, id DESC',
      [...visible.args, customerId],
    );
    final ids = [for (final r in rows) r['id'] as String];
    final lines = <String, List<Map<String, Object?>>>{};
    final refunds = <String, List<Map<String, Object?>>>{};
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, i + 500 > ids.length ? ids.length : i + 500);
      lines.addAll(await _lines(db, chunk));
      refunds.addAll(await _refunds(db, chunk));
    }
    final names = await _customerNames(db, rows);
    return [
      for (final r in rows)
        _item(
          r,
          lines[r['id']] ?? const [],
          refunds[r['id']] ?? const [],
          const [],
          names[r['customer_id']],
        ),
    ];
  }

  /// One sale with its lines and refunds (pending and voided included), or
  /// null when it is not in the local tables.
  Future<SaleHistoryItem?> byId(String id) async {
    final db = await _db.database;
    final rows = await db.query('sales', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final lines = await _lines(db, [id]);
    final refunds = await _refunds(db, [id]);
    final payments = await db.query(
      'sale_payments',
      where: 'sale_id = ?',
      whereArgs: [id],
      orderBy: 'position ASC',
    );
    return _item(
      rows.single,
      lines[id] ?? const [],
      refunds[id] ?? const [],
      payments,
      (await _customerNames(db, rows))[rows.single['customer_id']],
    );
  }

  /// Current customer names for the sales' customer ids: one query for the
  /// whole page, never one per row. A customer not (yet) in the local table
  /// is simply absent: the sale then shows "Customer", not "Walk-in".
  Future<Map<String, String>> _customerNames(
    Database db,
    List<Map<String, Object?>> sales,
  ) async {
    final ids = {
      for (final r in sales)
        if (r['customer_id'] case final String c when c.isNotEmpty) c,
    };
    if (ids.isEmpty) return const {};
    final rows = await db.query(
      'customers',
      columns: ['id', 'name'],
      where: 'id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids.toList(),
    );
    return {
      for (final r in rows)
        if ('${r['name'] ?? ''}'.trim().isNotEmpty)
          r['id'] as String: '${r['name']}'.trim(),
    };
  }

  /// The part of a typed phone worth matching: its last up-to-9 digits
  /// without leading zeros, so `0912776979`, `912776979` and `+249912776979`
  /// all find the same customer. Null when the text is not phone-like (fewer
  /// than 4 digits, or it holds letters).
  static String? phoneTail(String raw) {
    if (RegExp(r'[^\d\s+\-()]').hasMatch(raw)) return null;
    final digits = raw
        .replaceAll(RegExp(r'\D'), '')
        .replaceFirst(RegExp(r'^0+'), '');
    if (digits.length < 4) return null;
    return digits.length > 9 ? digits.substring(digits.length - 9) : digits;
  }

  /// Refund rows per sale id, newest first. A `rejected` row is kept (the
  /// UI flags it) but never counted: see [SaleHistoryItem.refundedTotal].
  Future<Map<String, List<Map<String, Object?>>>> _refunds(
    Database db,
    List<String> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final rows = await db.query(
      'sale_refunds',
      where: 'sale_id IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'occurred_at DESC, id DESC',
    );
    final out = <String, List<Map<String, Object?>>>{};
    for (final r in rows) {
      (out[r['sale_id'] as String] ??= []).add(r);
    }
    return out;
  }

  /// Refunded quantity per line id from the non-voided refund rows.
  static Map<String, double> _returned(List<Map<String, Object?>> refunds) {
    final out = <String, double>{};
    for (final r in refunds) {
      if (r['sync_state'] == 'rejected') continue;
      final raw = r['json'];
      if (raw is! String) continue;
      final Object? j;
      try {
        j = jsonDecode(raw);
      } on FormatException {
        continue;
      }
      final items = j is Map ? j['items'] : null;
      if (items is! List) continue;
      for (final it in items) {
        if (it is! Map || it['sale_item'] is! String) continue;
        out[it['sale_item'] as String] =
            (out[it['sale_item'] as String] ?? 0) +
            (double.tryParse('${it['quantity']}') ?? 0);
      }
    }
    return out;
  }

  static SaleHistoryItem _item(
    Map<String, Object?> r,
    List<Map<String, Object?>> lines,
    List<Map<String, Object?>> refunds, [
    List<Map<String, Object?>> payments = const [],
    String? customerName,
  ]) {
    final returned = _returned(refunds);
    final syncState = r['sync_state'] as String? ?? 'pending';
    final receipt = (r['receipt_number'] as String?)?.isNotEmpty == true
        ? r['receipt_number'] as String
        : r['local_receipt_number'] as String?;
    return SaleHistoryItem(
      id: r['id'] as String,
      clientSaleId: r['id'] as String,
      receiptNumber: receipt,
      shopId: r['shop_id'] as String?,
      shopName: null,
      customerId: r['customer_id'] as String?,
      customerName: customerName,
      paymentMethod: (r['payment_method'] as String?) ?? '',
      total: _d(r['net_amount']),
      taxAmount: _d(r['tax_amount']),
      taxRate: _d(r['tax_rate']),
      taxInclusive: r['tax_inclusive'] == 1,
      itemCount: lines.length,
      status: syncState == 'rejected'
          ? SaleHistoryStatus.failed
          : SaleHistoryStatus.fromString(r['status'] as String?),
      createdAt: DateTime.parse(r['occurred_at'] as String).toUtc(),
      isOfflinePending: syncState != 'synced',
      offlineErrorMessage: syncState == 'rejected'
          ? readableReason(r['error_message'] as String?)
          : null,
      items: [
        for (final l in lines)
          SaleHistoryLineItem(
            lineId: l['id'] as String,
            returnedQuantity: returned[l['id'] as String] ?? 0,
            isCustom: l['is_custom'] == 1,
            productId: (l['product_id'] as String?) ?? '',
            productName: (l['product_name'] as String?) ?? '',
            quantity: _d(l['quantity']),
            unitPrice: _d(l['unit_price']),
            subtotal: _d(l['line_total']),
            discount: _d(l['discount']),
            unit: switch (_unit(l['snapshot_json'])) {
              '' => (l['product_unit'] as String?) ?? '',
              final unit => unit,
            },
          ),
      ],
      discount: _d(r['discount']),
      subtotal: _d(r['subtotal']),
      taxName: (r['tax_name'] as String?) ?? '',
      payments: [
        for (final p in payments)
          SaleHistoryPayment(
            method: (p['method'] as String?) ?? '',
            amount: _d(p['amount']),
          ),
      ],
      refunds: [
        for (final f in refunds)
          SaleHistoryRefund(
            reference: (f['reference'] as String?) ?? (f['id'] as String),
            total: _d(f['total']),
            createdAt:
                DateTime.tryParse('${f['occurred_at']}')?.toUtc() ??
                DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
            syncState: (f['sync_state'] as String?) ?? 'synced',
            errorMessage: readableReason(f['error_message'] as String?),
            method: (f['method'] as String?) ?? '',
          ),
      ],
    );
  }

  static String _unit(Object? snapshot) {
    try {
      final j = jsonDecode('${snapshot ?? '{}'}');
      return j is Map ? '${j['unit'] ?? ''}'.trim().toLowerCase() : '';
    } on FormatException {
      return '';
    }
  }

  /// Display-only conversion of a stored decimal string.
  static double _d(Object? v) => double.tryParse('${v ?? ''}') ?? 0;
}

/// The part of a stored server rejection that is fit for a person: a trailing
/// `(some_code)` is dropped, and a bare code (`limit_exceeded`) becomes null
/// so the screen shows its localized "no reason" line instead.
String? readableReason(String? raw) {
  var text = raw?.trim() ?? '';
  text = text.replaceFirst(RegExp(r'\s*\([A-Za-z0-9_.\-]+\)\s*$'), '').trim();
  if (text.isEmpty) return null;
  if (RegExp(r'^[A-Za-z0-9_.\-]+$').hasMatch(text)) return null;
  return text;
}
