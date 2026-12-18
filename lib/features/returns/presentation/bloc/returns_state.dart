part of 'returns_bloc.dart';

enum ReturnsSubmitStatus { idle, loading, success, failure }

class ReturnsState extends Equatable {
  final SaleHistoryItem? sale;

  /// Selected sale lines: server line id -> quantity to return.
  final Map<String, double> selected;
  final ReturnsSubmitStatus submitStatus;
  final RefundResponseDto? refundResult;
  final String? errorMessage;

  /// The refund method the merchant picked (split sales only).
  final String? method;

  const ReturnsState({
    required this.sale,
    required this.selected,
    required this.submitStatus,
    required this.refundResult,
    required this.errorMessage,
    this.method,
  });

  factory ReturnsState.initial() => const ReturnsState(
    sale: null,
    selected: {},
    submitStatus: ReturnsSubmitStatus.idle,
    refundResult: null,
    errorMessage: null,
  );

  SaleHistoryLineItem? lineById(String lineId) {
    for (final l in sale?.items ?? const <SaleHistoryLineItem>[]) {
      if (l.lineId == lineId) return l;
    }
    return null;
  }

  double get refundTotal {
    double total = 0;
    for (final e in selected.entries) {
      final line = lineById(e.key);
      if (line != null) total += sale!.refundFor(line, e.value);
    }
    return total;
  }

  static BigInt _cents(double v) => BigInt.from((v * 100).round());

  /// Where this sale's money may go back; null before a sale is loaded.
  RefundPlan? get plan {
    final s = sale;
    if (s == null) return null;
    final parts = <String, BigInt>{};
    for (final p in s.payments) {
      parts[p.method] = (parts[p.method] ?? BigInt.zero) + _cents(p.amount);
    }
    final done = <String, BigInt>{};
    for (final r in s.refunds) {
      if (r.isRejected) continue;
      done[r.method] = (done[r.method] ?? BigInt.zero) + _cents(r.total);
    }
    return RefundPolicy.plan(
      paymentMethod: s.paymentMethod,
      parts: parts,
      refundedCents: done,
    );
  }

  /// The single method, the chosen one, or null while undecided / blocked.
  String? get effectiveMethod {
    final p = plan;
    if (p == null || p.isBlocked) return null;
    if (!p.needsChoice) return p.options.first.method;
    return p.optionFor(method ?? '') == null ? null : method;
  }

  /// Split sale: the selection is worth more than the chosen method's part.
  bool get exceedsMethodPart {
    final cap = plan?.optionFor(effectiveMethod ?? '')?.remainingCents;
    return cap != null && _cents(refundTotal) > cap;
  }

  bool get hasSelection => selected.isNotEmpty;

  int get selectedLineCount => selected.length;

  /// Lines that still have something to return.
  List<SaleHistoryLineItem> get returnableLines => [
    for (final l in sale?.items ?? const <SaleHistoryLineItem>[])
      if (l.returnableQuantity > 0) l,
  ];

  bool get allSelected =>
      returnableLines.isNotEmpty &&
      returnableLines.every((l) => selected.containsKey(l.lineId));

  ReturnsState copyWith({
    SaleHistoryItem? sale,
    Map<String, double>? selected,
    ReturnsSubmitStatus? submitStatus,
    RefundResponseDto? refundResult,
    String? errorMessage,
    String? method,
  }) {
    return ReturnsState(
      sale: sale ?? this.sale,
      selected: selected ?? this.selected,
      submitStatus: submitStatus ?? this.submitStatus,
      refundResult: refundResult ?? this.refundResult,
      errorMessage: errorMessage,
      method: method ?? this.method,
    );
  }

  @override
  List<Object?> get props => [
    sale,
    selected,
    submitStatus,
    refundResult,
    errorMessage,
    method,
  ];
}
