import '../../pos/domain/sale_math.dart';

/// What returning [qty] of a line gives back in total, in cents: the line's
/// share of what the customer really [paid] (sale discount and tax included),
/// as the server computes it. [weight] is the sum of all line totals; [qty] and
/// [sold] are thousandths. Take the difference of two calls (before and after)
/// so the parts of a line always add up to its share exactly.
BigInt refundShareCents({
  required ExactDecimal paid,
  required ExactDecimal line,
  required ExactDecimal weight,
  required BigInt qty,
  required BigInt sold,
}) => ExactDecimal.divRoundHalfUp(
  paid.units *
      line.units *
      qty *
      BigInt.from(100) *
      BigInt.from(10).pow(weight.scale),
  weight.units * sold * BigInt.from(10).pow(paid.scale + line.scale),
);
