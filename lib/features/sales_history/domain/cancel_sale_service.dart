import 'package:amana_pos/core/sync/local_writer.dart';
import 'package:sqflite/sqflite.dart';
import 'package:amana_pos/core/sync/sync_schema.dart';
import 'package:amana_pos/features/debts/data/debt_store.dart';
import 'package:amana_pos/features/pos/data/local/sale_local_store.dart';
import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';

enum CancelOutcome {
  done,
  hasRefunds,
  notAllowed,
  notFound,

  /// The customer already paid money on account that only this sale's credit
  /// explains; cancelling would leave a negative (unexplained) balance.
  debtAlreadyPaid,
}

/// The only writer of local sale cancels. One [LocalWriter.write]: the sale
/// status and the `sale.cancel` outbox row commit together. Stock is
/// re-based from the server's `stock_after` when it syncs (like refunds).
class CancelSaleService {
  CancelSaleService({required LocalWriter writer, DateTime Function()? now})
    : _writer = writer,
      _now = now ?? DateTime.now;

  final LocalWriter _writer;
  final DateTime Function() _now;

  static const int reasonMax = 500;

  static const Set<String> tables = {
    'sale_refunds',
    SaleLocalStore.sales,
    SaleLocalStore.items,
    SyncTables.outbox,
  };

  /// Trim, cut to [reasonMax] by whole characters; null when blank.
  static String? cutReason(String? raw) {
    final t = String.fromCharCodes((raw ?? '').trim().runes.take(reasonMax));
    return t.isEmpty ? null : t;
  }

  Future<CancelOutcome> cancel({required String saleId, String? reason}) {
    final now = _now().toUtc();
    final why = cutReason(reason);
    return _writer.write(
      tables: tables,
      body: (scope) async {
        final txn = scope.txn;
        final rows = await txn.query(
          SaleLocalStore.sales,
          where: 'id = ?',
          whereArgs: [saleId],
          limit: 1,
        );
        if (rows.isEmpty) return CancelOutcome.notFound;
        final s = rows.first;
        if (s['status'] == 'cancelled' || s['sync_state'] == 'rejected') {
          return CancelOutcome.notAllowed;
        }
        final refunds = await txn.query(
          'sale_refunds',
          columns: ['id'],
          where: "sale_id = ? AND sync_state != 'rejected'",
          whereArgs: [saleId],
          limit: 1,
        );
        if (refunds.isNotEmpty) return CancelOutcome.hasRefunds;
        if (await _wouldOverpay(txn, s)) return CancelOutcome.debtAlreadyPaid;
        await txn.update(
          SaleLocalStore.sales,
          {'status': 'cancelled'},
          where: 'id = ?',
          whereArgs: [saleId],
        );
        await scope.enqueue(
          entity: 'sale',
          op: 'cancel',
          entityId: saleId,
          occurredAt: now,
          payload: {
            'sale_id': saleId,
            if (why != null) 'reason': why,
            'occurred_at': now.toIso8601String(),
          },
          dependsOn: s['sync_state'] != 'synced' ? [saleId] : const [],
        );
        return CancelOutcome.done;
      },
    );
  }

  /// True when [sale] put credit on a customer whose balance would go below
  /// zero without it (payments or write-offs already count against it).
  Future<bool> _wouldOverpay(
    DatabaseExecutor txn,
    Map<String, Object?> sale,
  ) async {
    final customer = sale['customer_id'] as String?;
    if (customer == null || customer.isEmpty) return false;
    final parts = await txn.query(
      SaleLocalStore.payments,
      where: "sale_id = ? AND method = 'credit'",
      whereArgs: [sale['id']],
    );
    var credit = BigInt.zero;
    for (final p in parts) {
      credit += Cents.parse('${p['amount']}') ?? BigInt.zero;
    }
    if (parts.isEmpty && sale['payment_method'] == 'credit') {
      credit = Cents.parse('${sale['net_amount']}') ?? BigInt.zero;
    }
    if (credit <= BigInt.zero) return false;
    final balance = await const DebtStore().balance(txn, customer);
    return balance - credit < BigInt.zero;
  }
}
