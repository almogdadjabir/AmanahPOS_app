import 'package:amana_pos/core/sync/contract/sync_contract.dart';
import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

PushResult _r({String? message, Map<String, dynamic>? errors, String? detail}) =>
    PushResult(
      mutationId: 'm',
      status: PushStatus.rejected,
      message: message,
      errors: errors,
      extra: {if (detail != null) 'detail': detail},
    );

void main() {
  test('plan limit keeps the numbers from detail', () {
    expect(
      SyncEngine.rejectionMessage(
        _r(
          message: 'You reached your plan limit.',
          detail: 'Product limit reached (12/10).',
        ),
      ),
      'You reached your plan limit.\nProduct limit reached (12/10).',
    );
  });

  test('generic text plus every field message, no repeats', () {
    expect(
      SyncEngine.rejectionMessage(
        _r(
          message: 'Invalid payload.',
          detail: 'Invalid payload.',
          errors: {
            'price': ['Must be >= 0'],
            'name': ['Required', 'Must be >= 0'],
          },
        ),
      ),
      'Invalid payload.\nMust be >= 0\nRequired',
    );
  });

  test('nothing sent means nothing added', () {
    expect(SyncEngine.rejectionMessage(_r()), isNull);
  });
}
