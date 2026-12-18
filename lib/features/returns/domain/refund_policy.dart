/// Where a refund of one sale may go. Pure rules, no I/O, shared by the
/// authoritative writer ([RefundService]) and the return screen so what the
/// merchant is shown is exactly what is accepted and persisted.
///
/// Verified contract (docs/BE_GAPS.md, desktop issues #65/#66):
/// * the BE takes ONE refund `method` per refund;
/// * a sale with an on-account (credit) part is NOT refundable: mobile
///   creates no debt adjustment, so refunding it would either invent cash or
///   leave the customer's debt wrong;
/// * a split sale has no single method, so the refund must name one of the
///   methods the sale was really paid with, and can never exceed what that
///   method originally received minus what was already refunded through it.
///   The BE has not confirmed a split rule, so nothing else is guessed.
enum RefundBlock {
  /// The sale (or part of it) was sold on account.
  onAccount,

  /// Paid with a method the refund contract does not cover (loyalty points).
  unsupportedMethod,

  /// A split sale whose persisted allocations are missing: the destination
  /// cannot be verified, so nothing is guessed.
  allocationsUnavailable,
}

class RefundOption {
  const RefundOption(this.method, this.remainingCents);

  final String method;

  /// How much more can still go back through [method]; null when the sale
  /// was paid with this single method (the sale-level cap applies).
  final BigInt? remainingCents;
}

class RefundPlan {
  const RefundPlan.blocked(RefundBlock this.block) : options = const [];
  const RefundPlan.allowed(this.options) : block = null;

  final RefundBlock? block;
  final List<RefundOption> options;

  bool get isBlocked => block != null;

  /// A split sale: the merchant has to pick one of [options].
  bool get needsChoice => options.length > 1;

  RefundOption? optionFor(String method) {
    for (final o in options) {
      if (o.method == method) return o;
    }
    return null;
  }
}

class RefundPolicy {
  const RefundPolicy._();

  static const Set<String> singleMethods = {
    'cash',
    'bankak',
    'card',
    'bank_transfer',
    'mobile_wallet',
  };

  /// [parts]: persisted payment allocations as method -> cents (credit
  /// included). [refundedCents]: non-rejected refunds so far, method -> cents.
  static RefundPlan plan({
    required String paymentMethod,
    required Map<String, BigInt> parts,
    required Map<String, BigInt> refundedCents,
  }) {
    final hasCredit =
        paymentMethod == 'credit' ||
        parts.entries.any((e) => e.key == 'credit' && e.value > BigInt.zero);
    if (hasCredit) return const RefundPlan.blocked(RefundBlock.onAccount);

    if (paymentMethod == 'split') {
      final options = <RefundOption>[];
      for (final e in parts.entries) {
        if (!singleMethods.contains(e.key) || e.value <= BigInt.zero) continue;
        final left = e.value - (refundedCents[e.key] ?? BigInt.zero);
        options.add(
          RefundOption(e.key, left < BigInt.zero ? BigInt.zero : left),
        );
      }
      if (options.isEmpty) {
        return const RefundPlan.blocked(RefundBlock.allocationsUnavailable);
      }
      return RefundPlan.allowed(options);
    }

    if (singleMethods.contains(paymentMethod)) {
      return RefundPlan.allowed([RefundOption(paymentMethod, null)]);
    }
    return const RefundPlan.blocked(RefundBlock.unsupportedMethod);
  }
}
