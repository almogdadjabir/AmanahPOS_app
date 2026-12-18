import 'dart:convert';

import 'package:amana_pos/config/providers/feature_bloc_providers.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/time/business_day.dart';
import 'package:amana_pos/features/dashboard/data/local/local_dashboard_queries.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_history_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/sales_history_screen.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';

/// Where a number on the report leads.

/// The product page, read from this phone's catalog. Nothing happens when the
/// product is no longer there.
Future<void> openReportProduct(BuildContext context, String productId) async {
  ProductData? product;
  try {
    final db = await getIt<OfflineDb>().database;
    final rows = await db.query(
      'products',
      columns: ['json'],
      where: 'id = ?',
      whereArgs: [productId],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      final j = jsonDecode(rows.first['json'] as String);
      if (j is Map) {
        product = ProductData.fromJson(Map<String, dynamic>.from(j));
      }
    }
  } catch (_) {
    product = null;
  }
  if (product == null || !context.mounted) return;
  openProductDetail(context, product);
}

/// The sales behind one payment method in these days. "On account" opens
/// Debts, which is where that money is followed up.
void openReportSales(
  BuildContext context, {
  required String method,
  required DateTime from,
  required DateTime to,
}) {
  if (method == 'credit') {
    Navigator.of(context).pushNamed(RouteStrings.debtsScreen);
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => FeatureBlocProviders.salesHistory(
        child: SalesHistoryScreen(
          initialFilters: SalesHistoryFilters(
            date: SalesDatePreset.custom,
            customFrom: from,
            customTo: to,
            payment: method,
          ),
        ),
      ),
    ),
  );
}

/// One return in the period, for the returns list.
typedef ReportRefund = ({
  String id,
  String saleId,
  String at,
  String method,
  int cents,
  String? receipt,
});

/// The returns dated inside [from]..[to], newest first, read from this
/// phone. Null when they cannot be read (never an empty list in its place).
Future<List<ReportRefund>?> loadReportRefunds({
  required DateTime from,
  required DateTime to,
  String? shopId,
  String? tenantId,
}) async {
  try {
    final zone = getIt<BusinessClock>().zone;
    final range = (
      start: BusinessDay.fromDate(from).utcTextRange(zone).start,
      end: BusinessDay.fromDate(to).utcTextRange(zone).end,
    );
    final db = await getIt<OfflineDb>().database;
    return await LocalDashboardQueries.refundRowsBetween(
      db,
      range.start,
      range.end,
      shopId,
      tenantId,
    );
  } catch (_) {
    return null;
  }
}
