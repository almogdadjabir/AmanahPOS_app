import 'package:amana_pos/features/debts/data/debt_store.dart';
import 'dart:convert';

import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/sync/appliers/applier_support.dart'
    show localUserName;
import 'package:amana_pos/features/receipt/data/business_logo_store.dart';
import 'package:amana_pos/features/receipt/domain/receipt_doc.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';

/// Business, settings and names a receipt needs beyond the sale itself.
class ReceiptContext {
  final ReceiptBusiness business;
  final ReceiptSettings settings;
  final String? cashierName;
  final String? customerName;

  /// What the customer owes now. Null when it cannot be known on this device.
  final double? customerOwes;

  const ReceiptContext({
    required this.business,
    required this.settings,
    this.cashierName,
    this.customerName,
    this.customerOwes,
  });
}

/// Reads the receipt's business row, receipt settings, cashier and customer
/// from the local database (offline first: nothing here touches the network).
class ReceiptContextLoader {
  ReceiptContextLoader(this._db, {BusinessLogoStore? logos}) : _logos = logos;

  final OfflineDb _db;

  /// Reads the logo picture (kept on disk after the first download). Null: no logo.
  final BusinessLogoStore? _logos;

  Future<ReceiptContext> load(SaleHistoryItem sale) async {
    final db = await _db.database;
    final feed = await _json(
      db.query(
        'synced_entities',
        columns: ['json'],
        where: 'entity = ?',
        whereArgs: ['business'],
        limit: 1,
      ),
    );
    final legacy = feed.isEmpty
        ? await _json(db.query('businesses', columns: ['json'], limit: 1))
        : const <String, dynamic>{};
    final row = feed.isNotEmpty ? feed : legacy;

    final paper = row['receipt_paper_width'];
    final footer = (row['receipt_footer'] as String? ?? '').trim();
    final settings = ReceiptSettings(
      paperMm: ReceiptSettings.normalizePaper(
        paper is num ? paper.toInt() : int.tryParse('$paper') ?? 80,
      ),
      showLogo: row['receipt_show_logo'] != false,
      footer: footer.length > ReceiptSettings.footerMaxLength
          ? footer.substring(0, ReceiptSettings.footerMaxLength)
          : footer,
    );

    final business = ReceiptBusiness(
      name: (row['name'] as String? ?? '').trim(),
      phone: (row['phone'] as String? ?? '').trim(),
      currency: (row['currency'] as String? ?? '').trim(),
      logo: await _logos?.load(_logoUrl(feed, legacy)),
      timezone: row['timezone'] as String?,
    );

    final saleRow = await db.query(
      'sales',
      columns: ['cashier_id', 'customer_id'],
      where: 'id = ?',
      whereArgs: [sale.id],
      limit: 1,
    );
    final cashierId = saleRow.isEmpty
        ? null
        : saleRow.first['cashier_id'] as String?;
    final customerId = saleRow.isEmpty
        ? sale.customerId
        : saleRow.first['customer_id'] as String?;

    String? customerName;
    if (customerId != null && customerId.isNotEmpty) {
      final c = await db.query(
        'customers',
        columns: ['name'],
        where: 'id = ?',
        whereArgs: [customerId],
        limit: 1,
      );
      customerName = c.isEmpty ? null : c.first['name'] as String?;
    }

    // What the customer owes now, from this phone's records (shown only when
    // the sale has an on-account part).
    double? customerOwes;
    if (customerId != null && customerId.isNotEmpty) {
      try {
        final owes = await const DebtStore().balance(db, customerId);
        customerOwes = owes.toDouble() / 100;
      } on FormatException {
        // An unreadable amount: leave the owed line off rather than print a
        // wrong figure.
      }
    }

    return ReceiptContext(
      business: business,
      settings: settings,
      cashierName: await localUserName(db, cashierId),
      customerName: customerName,
      customerOwes: customerOwes,
    );
  }

  /// The sync feed carries `logo_url`; the older REST row calls it `logo`.
  static String? _logoUrl(
    Map<String, dynamic> feed,
    Map<String, dynamic> legacy,
  ) {
    for (final v in [feed['logo_url'], legacy['logo']]) {
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }

  Future<Map<String, dynamic>> _json(
    Future<List<Map<String, Object?>>> query,
  ) async {
    final rows = await query;
    if (rows.isEmpty) return const {};
    final raw = rows.first['json'];
    if (raw is! String) return const {};
    try {
      final d = jsonDecode(raw);
      return d is Map<String, dynamic> ? d : const {};
    } on FormatException {
      return const {};
    }
  }
}
