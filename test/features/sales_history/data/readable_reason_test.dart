import 'package:amana_pos/features/sales_history/data/local/local_sales_history.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('readableReason', () {
    test('keeps a human sentence', () {
      expect(
        readableReason('Your plan limit reached (50/50).'),
        'Your plan limit reached (50/50).',
      );
    });

    test('drops a trailing backend code in parentheses', () {
      expect(
        readableReason('Your plan limit reached (limit_exceeded)'),
        'Your plan limit reached',
      );
    });

    test('a bare code is not shown at all', () {
      expect(readableReason('limit_exceeded'), isNull);
      expect(readableReason('refund_exceeds_sold'), isNull);
    });

    test('empty or missing is null', () {
      expect(readableReason(null), isNull);
      expect(readableReason('   '), isNull);
    });
  });
}
