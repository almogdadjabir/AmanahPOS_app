import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:flutter_test/flutter_test.dart';

SaleHistoryLineItem _line(
  String id, {
  required double quantity,
  required double subtotal,
  double returned = 0,
  String unit = '',
}) => SaleHistoryLineItem(
  lineId: id,
  productId: id,
  productName: id,
  quantity: quantity,
  unitPrice: subtotal / quantity,
  subtotal: subtotal,
  returnedQuantity: returned,
  unit: unit,
);

SaleHistoryItem _sale(double total, List<SaleHistoryLineItem> items) =>
    SaleHistoryItem(
      id: 's',
      clientSaleId: 'c',
      receiptNumber: 'R',
      shopId: null,
      shopName: null,
      customerId: null,
      customerName: null,
      paymentMethod: 'cash',
      total: total,
      itemCount: items.length,
      status: SaleHistoryStatus.completed,
      createdAt: DateTime.utc(2026, 12, 10),
      isOfflinePending: false,
      offlineErrorMessage: null,
      items: items,
    );

void main() {
  test('a line refunds its share of what was paid', () {
    final a = _line('a', quantity: 2, subtotal: 8000);
    final b = _line('b', quantity: 1, subtotal: 2000);
    final sale = _sale(9000, [a, b]); // 1000 off the whole cart
    expect(sale.refundFor(a, 1), 3600);
    expect(sale.refundFor(b, 1), 1800);
  });

  test('the parts of one line add up to its share exactly', () {
    final a = _line('a', quantity: 3, subtotal: 100);
    final one = _sale(100, [a]).refundFor(a, 1);
    final rest = _line('a', quantity: 3, subtotal: 100, returned: 1);
    expect(one + _sale(100, [rest]).refundFor(rest, 2), closeTo(100, 1e-9));
  });

  test('weighed is known from the unit, even for a whole amount sold', () {
    expect(
      _line('m', quantity: 2, subtotal: 10, unit: 'kg').isMeasured,
      isTrue,
    );
    expect(
      _line('m', quantity: 2, subtotal: 10, unit: 'pcs').isMeasured,
      isFalse,
    );
    expect(_line('m', quantity: 2.5, subtotal: 10).isMeasured, isTrue);
  });
}
