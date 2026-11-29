import 'package:amana_pos/core/sync/appliers/sale_applier.dart';
import 'package:amana_pos/core/sync/contract/sync_contract.dart';

import '../../pos/support/sale_fixture.dart';

/// A sale as the server feed delivers it (one Tea line, 1000.00 cash).
Map<String, dynamic> feedSale(String id, String occurredAt) => {
  'id': id,
  'shop': kShop,
  'cashier': kCashier,
  'customer': null,
  'receipt_number': 'REC-1',
  'local_receipt_number': '',
  'device_id': kDevice,
  'total_amount': '1000.00',
  'discount_amount': '0.00',
  'tax_amount': '0.00',
  'tax_rate': '0.00',
  'tax_inclusive': false,
  'tax_name': '',
  'net_amount': '1000.00',
  'payment_method': 'cash',
  'status': 'completed',
  'occurred_at': occurredAt,
  'received_at': occurredAt,
  'occurred_at_suspect': false,
  'created_at': occurredAt,
  'payments': [
    {'method': 'cash', 'amount': '1000.00'},
  ],
  'items': [
    {
      'id': 'line-$id',
      'product': kP1,
      'product_name': 'Tea',
      'is_custom': false,
      'quantity': '2',
      'unit_price': '500.00',
      'unit_cost': '300.00',
      'discount': '0.00',
      'subtotal': '1000.00',
    },
  ],
};

/// Applies [data] like a pull would, on a fresh install.
Future<void> pullSale(SaleFixture f, String id, Map<String, dynamic> data) =>
    f.db.transaction(
      (txn) => SaleApplier().apply(
        txn,
        PullChange(
          seq: 1,
          entity: 'sale',
          op: 'upsert',
          id: id,
          version: 0,
          data: data,
        ),
      ),
    );
