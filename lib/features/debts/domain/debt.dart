enum DebtLedgerKind { sale, payment, writeoff }

/// One row of a customer's ledger. [amount] is always positive; the kind says
/// whether it adds to the debt (sale on account) or takes from it.
class DebtLedgerEntry {
  const DebtLedgerEntry({
    required this.id,
    required this.kind,
    required this.amount,
    required this.at,
    this.method = '',
    this.note = '',
    this.userName,
    this.receiptNumber,
    this.rejected = false,
    this.balanceAfter,
  });

  final String id;
  final DebtLedgerKind kind;
  final BigInt amount;
  final DateTime at;
  final String method;
  final String note;
  final String? userName;
  final String? receiptNumber;

  /// The server refused it (a payment or write-off). Kept for the record, not
  /// counted in the balance.
  final bool rejected;

  /// What the customer owed right after this row, counting the rows on this
  /// phone from the oldest. Null for a rejected row (it changed nothing).
  final BigInt? balanceAfter;

  bool get adds => kind == DebtLedgerKind.sale;

  DebtLedgerEntry withBalanceAfter(BigInt? value) => DebtLedgerEntry(
    id: id,
    kind: kind,
    amount: amount,
    at: at,
    method: method,
    note: note,
    userName: userName,
    receiptNumber: receiptNumber,
    rejected: rejected,
    balanceAfter: value,
  );

  /// Fills [balanceAfter] on every row of one customer's ledger (any order in,
  /// newest first out). The start is zero: this phone holds the whole record,
  /// there is no opening balance to invent. Rows at the same instant count
  /// sales first so the running figure never dips below the truth.
  static List<DebtLedgerEntry> withRunningBalance(
    Iterable<DebtLedgerEntry> rows,
  ) {
    final asc = rows.toList()
      ..sort((a, b) {
        final byTime = a.at.compareTo(b.at);
        if (byTime != 0) return byTime;
        final byKind = (a.adds ? 0 : 1).compareTo(b.adds ? 0 : 1);
        return byKind != 0 ? byKind : a.id.compareTo(b.id);
      });
    var running = BigInt.zero;
    final out = <DebtLedgerEntry>[];
    for (final e in asc) {
      if (e.rejected) {
        out.add(e.withBalanceAfter(null));
        continue;
      }
      running += e.adds ? e.amount : -e.amount;
      out.add(e.withBalanceAfter(running));
    }
    return out.reversed.toList();
  }
}

/// How long a debt has been outstanding. There is no due date in the data, so
/// these are ages, never "overdue".
enum DebtAge {
  under7,
  from7to30,
  from31to60,
  over60;

  static DebtAge ofDays(int days) => days < 7
      ? under7
      : days <= 30
      ? from7to30
      : days <= 60
      ? from31to60
      : over60;
}

/// A customer who owes money.
class Debtor {
  const Debtor({
    required this.customerId,
    required this.name,
    required this.balance,
    this.lastAt,
    this.phone = '',
    this.since,
    this.inactive = false,
  });

  final String customerId;
  final String name;
  final BigInt balance;
  final DateTime? lastAt;
  final String phone;

  /// When the oldest sale on account not yet paid off was made. Payments and
  /// write-offs settle the oldest sales first.
  final DateTime? since;

  /// Deactivated, but the money is still owed.
  final bool inactive;
}
