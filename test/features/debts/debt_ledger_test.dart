import 'package:amana_pos/features/debts/domain/debt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DebtLedgerEntry e(
    String id,
    DebtLedgerKind k,
    int cents,
    int day, {
    bool rejected = false,
  }) => DebtLedgerEntry(
    id: id,
    kind: k,
    amount: BigInt.from(cents),
    at: DateTime.utc(2026, 1, day),
    rejected: rejected,
  );

  test('running balance follows the statement and skips rejected rows', () {
    final out = DebtLedgerEntry.withRunningBalance([
      e('p1', DebtLedgerKind.payment, 30000, 2),
      e('s1', DebtLedgerKind.sale, 100000, 1),
      e('s2', DebtLedgerKind.sale, 50000, 3),
      e('p2', DebtLedgerKind.payment, 99999, 4, rejected: true),
      e('w1', DebtLedgerKind.writeoff, 10000, 5),
    ]);
    expect(out.map((x) => x.id), ['w1', 'p2', 's2', 'p1', 's1']);
    expect(out.map((x) => x.balanceAfter), [
      BigInt.from(110000),
      null,
      BigInt.from(120000),
      BigInt.from(70000),
      BigInt.from(100000),
    ]);
  });

  test('same-instant sale counts before the payment', () {
    final out = DebtLedgerEntry.withRunningBalance([
      e('p', DebtLedgerKind.payment, 500, 1),
      e('s', DebtLedgerKind.sale, 500, 1),
    ]);
    expect(out.last.balanceAfter, BigInt.from(500));
    expect(out.first.balanceAfter, BigInt.zero);
  });
}
