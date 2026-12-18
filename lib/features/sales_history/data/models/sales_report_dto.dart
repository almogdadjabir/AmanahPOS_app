// ─── Domain models ────────────────────────────────────────────────────────────

class SalesReportSummary {
  final double grossSalesAmount;
  final double netSalesAmount;
  final int salesCount;
  final double averageSaleAmount;
  final double refundAmount;
  final int refundCount;
  final double totalTaxCollected;

  const SalesReportSummary({
    required this.grossSalesAmount,
    required this.netSalesAmount,
    required this.salesCount,
    required this.averageSaleAmount,
    required this.refundAmount,
    required this.refundCount,
    this.totalTaxCollected = 0,
  });
}

class SalesTrendPoint {
  final String label;
  final double grossAmount;
  final double netAmount;
  final int salesCount;

  const SalesTrendPoint({
    required this.label,
    required this.grossAmount,
    required this.netAmount,
    required this.salesCount,
  });
}

class SalesTrend {
  final String interval; // "day" or "hour"
  final List<SalesTrendPoint> points;

  const SalesTrend({required this.interval, required this.points});
}

class PaymentMethodBreakdown {
  final String method;

  /// Net: [received] minus [refunded]. Can be below zero.
  final double amount;
  final int count;

  /// What sales put on this method, before refunds (null: not known, as from
  /// the server, which sends the net only).
  final double? receivedAmount;

  /// What refunds took back from this method (null: not known).
  final double? refundedAmount;

  const PaymentMethodBreakdown({
    required this.method,
    required this.amount,
    required this.count,
    this.receivedAmount,
    this.refundedAmount,
  });

  double get received => receivedAmount ?? (amount > 0 ? amount : 0);
  double get refunded => refundedAmount ?? (amount < 0 ? -amount : 0);
}

class SalesTopProduct {
  final String productId;
  final String name;
  final double quantitySold;
  final double grossAmount;
  final String? thumbnailUrl;

  /// Unsold list only (null elsewhere): the stock on hand, null when the
  /// product does not track stock.
  final double? stockQuantity;

  /// Whole days since the product last sold (any period); null = never sold.
  final int? daysSinceSold;

  /// Stock on hand at cost; null without stock or without a cost.
  final double? stockCostValue;

  const SalesTopProduct({
    required this.productId,
    required this.name,
    required this.quantitySold,
    required this.grossAmount,
    this.thumbnailUrl,
    this.stockQuantity,
    this.daysSinceSold,
    this.stockCostValue,
  });
}

class SalesTopCategory {
  final String categoryId;
  final String name;
  final double quantitySold;
  final double grossAmount;

  /// Profit of the costed lines of this category after returns; null when no
  /// line of it has a cost. [profitCoverage] is the share of its sales that
  /// had a cost (0..1).
  final double? profit;
  final double? profitCoverage;

  const SalesTopCategory({
    required this.categoryId,
    required this.name,
    required this.quantitySold,
    required this.grossAmount,
    this.profit,
    this.profitCoverage,
  });
}

/// A product customers gave back in the period (by the return date).
class SalesReturnedProduct {
  final String productId;
  final String name;
  final double quantity;
  final double amount;

  const SalesReturnedProduct({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.amount,
  });
}

class PeakHourStat {
  final int hour;
  final int salesCount;
  final double amount;

  const PeakHourStat({
    required this.hour,
    required this.salesCount,
    required this.amount,
  });
}

class DayOfWeekStat {
  final int weekday; // 1=Monday … 7=Sunday (ISO)
  final int salesCount;
  final double amount;

  const DayOfWeekStat({
    required this.weekday,
    required this.salesCount,
    required this.amount,
  });
}

/// Money that came in or went off the books without being a sale: customer
/// repayments, write-offs, and what customers owe right now. A repayment is
/// never revenue and a write-off is never cash.
class SalesCollections {
  final double repayments;
  final int repaymentCount;
  final double writeOffs;

  /// What customers owe NOW (not at the end of the report's period: past
  /// balances are not reconstructed).
  final double owedNow;
  final int debtorCount;

  const SalesCollections({
    required this.repayments,
    required this.repaymentCount,
    required this.writeOffs,
    required this.owedNow,
    required this.debtorCount,
  });
}

/// Stock that needs a look RIGHT NOW (a snapshot, not part of the period).
class SalesStockWatch {
  /// Tracked products at or below their minimum, including the ones out.
  final int needsAttention;
  final int outOfStock;

  /// Tracked products whose count is below zero (sold more than recorded).
  final int negative;

  const SalesStockWatch({
    required this.needsAttention,
    required this.outOfStock,
    required this.negative,
  });
}

/// Gross profit from the cost each sale line was rung up with. Only lines
/// that stored a cost count: a line without one is left out, never treated as
/// free, and [coverage] says how much of the period's line revenue that is.
class SalesProfit {
  /// Line revenue minus returns, over the lines that have a cost.
  final double costedSales;
  final double costOfGoods;

  /// Share (0 to 1) of all line revenue (before returns) whose cost is known.
  final double coverage;

  const SalesProfit({
    required this.costedSales,
    required this.costOfGoods,
    required this.coverage,
  });

  double get grossProfit => costedSales - costOfGoods;

  /// Gross profit over [costedSales]; null when nothing was sold at a cost.
  double? get margin => costedSales <= 0 ? null : grossProfit / costedSales;
}

class SalesReport {
  final String rangeFrom;
  final String rangeTo;
  final String currency;
  final SalesReportSummary summary;
  final SalesTrend trend;
  final List<PaymentMethodBreakdown> paymentMethods;
  final List<SalesTopProduct> topProducts;
  final List<SalesTopCategory> topCategories;
  final List<PeakHourStat> peakHours;
  final List<DayOfWeekStat> dayOfWeek;

  /// Null when no sale line of the range has a stored cost.
  final SalesProfit? profit;

  /// Repayments and balances; null from the server report (local only).
  final SalesCollections? collections;

  /// Current stock to look at; null when it cannot be read.
  final SalesStockWatch? stockWatch;

  /// Active catalog products that sold nothing in the range. Not cached.
  final List<SalesTopProduct> unsoldProducts;

  /// Products returned most in the range, by quantity. Local reports only.
  final List<SalesReturnedProduct> returnedProducts;

  const SalesReport({
    required this.rangeFrom,
    required this.rangeTo,
    required this.currency,
    required this.summary,
    required this.trend,
    required this.paymentMethods,
    required this.topProducts,
    required this.topCategories,
    required this.peakHours,
    required this.dayOfWeek,
    this.unsoldProducts = const [],
    this.returnedProducts = const [],
    this.profit,
    this.collections,
    this.stockWatch,
  });

  /// A day with only a return still has something to show.
  bool get isEmpty => summary.salesCount == 0 && summary.refundCount == 0;

  /// The server's own JSON shape, so a cached copy reads back through
  /// [SalesReportDto.fromJson] (offline "last loaded report").
  Map<String, dynamic> toJson() => {
    'range': {'from': rangeFrom, 'to': rangeTo},
    'currency': currency,
    'summary': {
      'gross_sales_amount': summary.grossSalesAmount,
      'net_sales_amount': summary.netSalesAmount,
      'sales_count': summary.salesCount,
      'average_sale_amount': summary.averageSaleAmount,
      'refund_amount': summary.refundAmount,
      'refund_count': summary.refundCount,
      'total_tax_collected': summary.totalTaxCollected,
    },
    'trend': {
      'interval': trend.interval,
      'points': [
        for (final p in trend.points)
          {
            'label': p.label,
            'gross_amount': p.grossAmount,
            'net_amount': p.netAmount,
            'sales_count': p.salesCount,
          },
      ],
    },
    'payment_methods': [
      for (final m in paymentMethods)
        {
          'method': m.method,
          'amount': m.amount,
          'count': m.count,
          'received_amount': ?m.receivedAmount,
          'refunded_amount': ?m.refundedAmount,
        },
    ],
    'top_products': [
      for (final p in topProducts)
        {
          'product_id': p.productId,
          'name': p.name,
          'quantity_sold': p.quantitySold,
          'gross_amount': p.grossAmount,
          'thumbnail_url': p.thumbnailUrl,
        },
    ],
    'top_categories': [
      for (final c in topCategories)
        {
          'category_id': c.categoryId,
          'name': c.name,
          'quantity_sold': c.quantitySold,
          'gross_amount': c.grossAmount,
          'profit': ?c.profit,
          'profit_coverage': ?c.profitCoverage,
        },
    ],
    'returned_products': [
      for (final r in returnedProducts)
        {
          'product_id': r.productId,
          'name': r.name,
          'quantity': r.quantity,
          'amount': r.amount,
        },
    ],
    'peak_hours': [
      for (final h in peakHours)
        {'hour': h.hour, 'sales_count': h.salesCount, 'amount': h.amount},
    ],
    'day_of_week': [
      for (final d in dayOfWeek)
        {'weekday': d.weekday, 'sales_count': d.salesCount, 'amount': d.amount},
    ],
    if (stockWatch != null)
      'stock_watch': {
        'needs': stockWatch!.needsAttention,
        'out': stockWatch!.outOfStock,
        'negative': stockWatch!.negative,
      },
    if (collections != null)
      'collections': {
        'repayments': collections!.repayments,
        'repayment_count': collections!.repaymentCount,
        'write_offs': collections!.writeOffs,
        'owed_now': collections!.owedNow,
        'debtor_count': collections!.debtorCount,
      },
    if (profit != null)
      'profit': {
        'costed_sales': profit!.costedSales,
        'cost_of_goods': profit!.costOfGoods,
        'coverage': profit!.coverage,
      },
  };
}

// ─── DTOs ─────────────────────────────────────────────────────────────────────

class SalesReportDto {
  final Map<String, dynamic> _json;
  const SalesReportDto._(this._json);

  factory SalesReportDto.fromJson(Map<String, dynamic> json) =>
      SalesReportDto._(json);

  SalesReport toDomain() {
    final range = (_json['range'] as Map<String, dynamic>?) ?? const {};
    final summaryJson = (_json['summary'] as Map<String, dynamic>?) ?? const {};
    final trendJson = (_json['trend'] as Map<String, dynamic>?) ?? const {};

    return SalesReport(
      rangeFrom: (range['from'] as String?) ?? '',
      rangeTo: (range['to'] as String?) ?? '',
      currency: _json['currency'] as String? ?? 'SDG',
      summary: SalesReportSummary(
        grossSalesAmount: (_summaryDouble(summaryJson, 'gross_sales_amount')),
        netSalesAmount: (_summaryDouble(summaryJson, 'net_sales_amount')),
        salesCount: summaryJson['sales_count'] as int? ?? 0,
        averageSaleAmount: (_summaryDouble(summaryJson, 'average_sale_amount')),
        refundAmount: (_summaryDouble(summaryJson, 'refund_amount')),
        refundCount: summaryJson['refund_count'] as int? ?? 0,
        totalTaxCollected: (_summaryDouble(summaryJson, 'total_tax_collected')),
      ),
      trend: SalesTrend(
        interval: trendJson['interval'] as String? ?? 'day',
        points: (trendJson['points'] as List<dynamic>? ?? const []).map((p) {
          final pt = p as Map<String, dynamic>;
          return SalesTrendPoint(
            label: (pt['label'] as String?) ?? '',
            grossAmount: _d(pt['gross_amount']),
            netAmount: _d(pt['net_amount']),
            salesCount: pt['sales_count'] as int? ?? 0,
          );
        }).toList(),
      ),
      paymentMethods: (_json['payment_methods'] as List<dynamic>? ?? const [])
          .map((p) {
            final m = p as Map<String, dynamic>;
            return PaymentMethodBreakdown(
              method: (m['method'] as String?) ?? '',
              amount: _d(m['amount']),
              count: m['count'] as int? ?? 0,
              receivedAmount: m['received_amount'] == null
                  ? null
                  : _d(m['received_amount']),
              refundedAmount: m['refunded_amount'] == null
                  ? null
                  : _d(m['refunded_amount']),
            );
          })
          .toList(),
      topProducts: (_json['top_products'] as List<dynamic>? ?? const []).map((
        p,
      ) {
        final prod = p as Map<String, dynamic>;
        return SalesTopProduct(
          productId: (prod['product_id'] as String?) ?? '',
          name: (prod['name'] as String?) ?? '',
          quantitySold: _d(prod['quantity_sold']),
          grossAmount: _d(prod['gross_amount']),
          thumbnailUrl: prod['thumbnail_url'] as String?,
        );
      }).toList(),
      topCategories: (_json['top_categories'] as List<dynamic>? ?? const [])
          .map((p) {
            final cat = p as Map<String, dynamic>;
            return SalesTopCategory(
              categoryId: (cat['category_id'] as String?) ?? '',
              name: (cat['name'] as String?) ?? '',
              quantitySold: _d(cat['quantity_sold']),
              grossAmount: _d(cat['gross_amount']),
              profit: cat['profit'] == null ? null : _d(cat['profit']),
              profitCoverage: cat['profit_coverage'] == null
                  ? null
                  : _d(cat['profit_coverage']),
            );
          })
          .toList(),
      returnedProducts:
          (_json['returned_products'] as List<dynamic>? ?? const []).map((p) {
            final r = p as Map<String, dynamic>;
            return SalesReturnedProduct(
              productId: (r['product_id'] as String?) ?? '',
              name: (r['name'] as String?) ?? '',
              quantity: _d(r['quantity']),
              amount: _d(r['amount']),
            );
          }).toList(),
      peakHours: (_json['peak_hours'] as List<dynamic>? ?? const []).map((p) {
        final h = p as Map<String, dynamic>;
        return PeakHourStat(
          hour: (h['hour'] as int?) ?? 0,
          salesCount: h['sales_count'] as int? ?? 0,
          amount: _d(h['amount']),
        );
      }).toList(),
      dayOfWeek: (_json['day_of_week'] as List<dynamic>? ?? const []).map((p) {
        final d = p as Map<String, dynamic>;
        return DayOfWeekStat(
          weekday: (d['weekday'] as int?) ?? 0,
          salesCount: d['sales_count'] as int? ?? 0,
          amount: _d(d['amount']),
        );
      }).toList(),
      stockWatch: _json['stock_watch'] is Map<String, dynamic>
          ? SalesStockWatch(
              needsAttention:
                  ((_json['stock_watch'] as Map)['needs'] as int?) ?? 0,
              outOfStock: ((_json['stock_watch'] as Map)['out'] as int?) ?? 0,
              negative:
                  ((_json['stock_watch'] as Map)['negative'] as int?) ?? 0,
            )
          : null,
      collections: _json['collections'] is Map<String, dynamic>
          ? SalesCollections(
              repayments: _d((_json['collections'] as Map)['repayments']),
              repaymentCount:
                  ((_json['collections'] as Map)['repayment_count'] as int?) ??
                  0,
              writeOffs: _d((_json['collections'] as Map)['write_offs']),
              owedNow: _d((_json['collections'] as Map)['owed_now']),
              debtorCount:
                  ((_json['collections'] as Map)['debtor_count'] as int?) ?? 0,
            )
          : null,
      profit: _json['profit'] is Map<String, dynamic>
          ? SalesProfit(
              costedSales: _d((_json['profit'] as Map)['costed_sales']),
              costOfGoods: _d((_json['profit'] as Map)['cost_of_goods']),
              coverage: _d((_json['profit'] as Map)['coverage']),
            )
          : null,
    );
  }

  static double _d(dynamic v) => (v as num?)?.toDouble() ?? 0.0;
  static double _summaryDouble(Map<String, dynamic> m, String key) =>
      _d(m[key]);
}
