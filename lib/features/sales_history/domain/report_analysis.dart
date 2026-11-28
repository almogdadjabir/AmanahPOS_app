import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';

/// Pure numbers behind the Reports screen and its share page: the change
/// against the previous period, the trend as a dense series and the
/// "What stood out" lines. No widgets, no translations: the screen turns the
/// results into words. [money] false is the cashier view: counts only.

/// Percent change from [previous] to [current], or null when there is nothing
/// to compare with (no previous period, or it was zero).
double? deltaPercent(double current, double? previous) {
  if (previous == null || previous <= 0) return null;
  return (current - previous) / previous * 100;
}

/// The headline number of a report: net sales, or the number of sales for a
/// cashier.
double headlineValue(SalesReport r, {required bool money}) =>
    money ? r.summary.netSalesAmount : r.summary.salesCount.toDouble();

/// The trend as bars: 24 slots for an hourly trend, one per point otherwise.
class TrendSeries {
  const TrendSeries({
    required this.hourly,
    required this.values,
    required this.counts,
    required this.days,
  });

  final bool hourly;
  final List<double> values;
  final List<int> counts;

  /// The day of each bar (daily trends); null entries when unparsable and for
  /// hourly trends.
  final List<DateTime?> days;
}

/// The hour of a trend point: its label ("14", "14:00") or its position.
int trendHourOf(String label, int index) {
  final plain = int.tryParse(label.trim());
  if (plain != null && plain >= 0 && plain < 24) return plain;
  final m = RegExp(r'^(\d{1,2}):').firstMatch(label.trim());
  final h = m == null ? null : int.tryParse(m.group(1)!);
  if (h != null && h >= 0 && h < 24) return h;
  return index.clamp(0, 23);
}

TrendSeries trendSeries(SalesTrend t, {required bool money}) {
  double v(SalesTrendPoint p) => money ? p.netAmount : p.salesCount.toDouble();
  if (t.interval == 'hour') {
    final values = List<double>.filled(24, 0);
    final counts = List<int>.filled(24, 0);
    for (var i = 0; i < t.points.length; i++) {
      final h = trendHourOf(t.points[i].label, i);
      values[h] += v(t.points[i]);
      counts[h] += t.points[i].salesCount;
    }
    return TrendSeries(
      hourly: true,
      values: values,
      counts: counts,
      days: List<DateTime?>.filled(24, null),
    );
  }
  return TrendSeries(
    hourly: false,
    values: [for (final p in t.points) v(p)],
    counts: [for (final p in t.points) p.salesCount],
    days: [for (final p in t.points) DateTime.tryParse(p.label)],
  );
}

/// The previous period's bars to draw as dashes over [current]'s, or null
/// when they cannot line up (other interval, nothing sold).
List<double>? previousMarks(
  SalesReport current,
  SalesReport? previous, {
  required bool money,
}) {
  if (previous == null) return null;
  if (previous.trend.interval != current.trend.interval) return null;
  final p = trendSeries(previous.trend, money: money);
  if (!p.values.any((v) => v > 0)) return null;
  return p.values;
}

enum InsightKind { bestDay, refunds, peakWindow }

enum RefundTrend { up, down, appeared }

/// One "What stood out" fact.
class Insight {
  const Insight._(
    this.kind, {
    this.pct = 0,
    this.day,
    this.hour = 0,
    this.count = 0,
    this.amount = 0,
    this.refundTrend,
  });

  final InsightKind kind;

  /// bestDay: percent above usual. refunds: percent change. peakWindow: the
  /// share of all sales in the window.
  final int pct;
  final DateTime? day;

  /// peakWindow: the first of the two hours.
  final int hour;
  final int count;
  final double amount;
  final RefundTrend? refundTrend;

  const Insight.bestDay({required DateTime day, required int pct})
    : this._(InsightKind.bestDay, day: day, pct: pct);

  const Insight.peakWindow({required int hour, required int pct})
    : this._(InsightKind.peakWindow, hour: hour, pct: pct);

  const Insight.refunds({
    required RefundTrend trend,
    required int pct,
    required int count,
    required double amount,
  }) : this._(
         InsightKind.refunds,
         refundTrend: trend,
         pct: pct,
         count: count,
         amount: amount,
       );
}

double _median(List<double> v) {
  final s = [...v]..sort();
  final n = s.length;
  return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
}

/// Up to [max] facts, best first: the best day against the usual day, the
/// change in refunds against the previous period, the busiest two hours.
List<Insight> computeInsights(
  SalesReport r,
  SalesReport? previous, {
  required bool money,
  int max = 3,
}) {
  final out = <Insight>[];

  // Best day: needs the best day and at least two other days with sales.
  final series = trendSeries(r.trend, money: money);
  if (!series.hourly) {
    var best = -1;
    for (var i = 0; i < series.values.length; i++) {
      if (series.values[i] > 0 &&
          (best < 0 || series.values[i] > series.values[best])) {
        best = i;
      }
    }
    final others = <double>[
      for (var i = 0; i < series.values.length; i++)
        if (i != best && series.values[i] > 0) series.values[i],
    ];
    final day = best < 0 ? null : series.days[best];
    if (day != null && others.length >= 2) {
      final usual = _median(others);
      if (usual > 0) {
        final pct = ((series.values[best] / usual - 1) * 100).round();
        if (pct >= 15) out.add(Insight.bestDay(day: day, pct: pct));
      }
    }
  }

  // Refunds against the previous period (only when there is one).
  if (previous != null) {
    final cur = money ? r.summary.refundAmount : r.summary.refundCount * 1.0;
    final prev = money
        ? previous.summary.refundAmount
        : previous.summary.refundCount * 1.0;
    if (cur > 0 && prev <= 0) {
      out.add(
        Insight.refunds(
          trend: RefundTrend.appeared,
          pct: 0,
          count: r.summary.refundCount,
          amount: r.summary.refundAmount,
        ),
      );
    } else if (prev > 0) {
      final ratio = cur / prev;
      if (ratio >= 1.25 || ratio <= 0.75) {
        out.add(
          Insight.refunds(
            trend: ratio >= 1 ? RefundTrend.up : RefundTrend.down,
            pct: ((ratio - 1).abs() * 100).round(),
            count: r.summary.refundCount,
            amount: r.summary.refundAmount,
          ),
        );
      }
    }
  }

  // Busiest two hours in a row, when they clearly stand out.
  final hours = List<double>.filled(24, 0);
  for (final h in r.peakHours) {
    if (h.hour >= 0 && h.hour < 24) {
      hours[h.hour] += money ? h.amount : h.salesCount.toDouble();
    }
  }
  final total = hours.fold<double>(0, (a, b) => a + b);
  if (total > 0 && r.summary.salesCount >= 5) {
    var bestHour = 0;
    var bestSum = -1.0;
    for (var h = 0; h < 23; h++) {
      final s = hours[h] + hours[h + 1];
      if (s > bestSum) {
        bestSum = s;
        bestHour = h;
      }
    }
    final share = bestSum / total;
    if (share >= 0.3) {
      out.add(Insight.peakWindow(hour: bestHour, pct: (share * 100).round()));
    }
  }

  return out.take(max).toList();
}

/// The single busiest hour (0-23) and its share of all sales, or null.
({int hour, double share})? peakHour(SalesReport r, {required bool money}) {
  final hours = List<double>.filled(24, 0);
  for (final h in r.peakHours) {
    if (h.hour >= 0 && h.hour < 24) {
      hours[h.hour] += money ? h.amount : h.salesCount.toDouble();
    }
  }
  final total = hours.fold<double>(0, (a, b) => a + b);
  if (total <= 0) return null;
  var p = 0;
  for (var i = 1; i < 24; i++) {
    if (hours[i] > hours[p]) p = i;
  }
  return (hour: p, share: hours[p] / total);
}

/// How the product list is ordered.
enum ProductSort { byValue, byQuantity, slowMovers }

/// Orders [items]. Slow movers = the LOWEST sellers among the products the
/// server sent (its `top_products` list): the server cannot sort or page the
/// ranking yet, so products that sold nothing never appear. See
/// docs/BE_GAPS.md "Reports: product ranking".
List<SalesTopProduct> sortProducts(
  List<SalesTopProduct> items,
  ProductSort sort,
) {
  final l = [...items];
  switch (sort) {
    case ProductSort.byValue:
      l.sort((a, b) => b.grossAmount.compareTo(a.grossAmount));
    case ProductSort.byQuantity:
      l.sort((a, b) => b.quantitySold.compareTo(a.quantitySold));
    case ProductSort.slowMovers:
      l.sort((a, b) => a.quantitySold.compareTo(b.quantitySold));
  }
  return l;
}
