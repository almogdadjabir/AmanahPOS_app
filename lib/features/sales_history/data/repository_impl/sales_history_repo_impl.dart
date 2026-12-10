import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_history.dart';
import 'package:amana_pos/features/sales_history/data/local/local_sales_report.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/domain/repositories/sales_history_repository.dart';
import 'package:fpdart/fpdart.dart';

class SalesHistoryRepoImpl extends SalesHistoryRepository {
  SalesHistoryRepoImpl({
    required LocalSalesHistory localHistory,
    required LocalSalesReport localReport,
    required BusinessClock clock,
  }) : _localHistory = localHistory,
       _localReport = localReport,
       _clock = clock;

  /// The list reads the local `sales` tables only (pending, rejected and
  /// pulled sales alike), online or not.
  final LocalSalesHistory _localHistory;

  /// Reports read the same local tables, so they agree with Home and the
  /// list and work offline.
  final LocalSalesReport _localReport;

  /// The business zone every date filter and report is cut in.
  final BusinessClock _clock;

  @override
  Future<Either<String?, SalesHistoryPage>> getSalesPage({
    required int page,
    int pageSize = 20,
    String? search,
    String? shopId,
    String? status,
    String? paymentMethod,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool onlyUnsynced = false,
  }) async {
    try {
      return Right(
        await _localHistory.page(
          page: page,
          pageSize: pageSize,
          search: search,
          shopId: shopId,
          status: status,
          paymentMethod: paymentMethod,
          dateFrom: dateFrom,
          dateTo: dateTo,
          onlyUnsynced: onlyUnsynced,
          timezone: _clock.zone,
        ),
      );
    } catch (_) {
      // Never leak exception text: the screen shows its localized failure.
      return const Left(null);
    }
  }

  @override
  Future<Either<String?, SalesReport>> getSalesReport({
    required DateTime from,
    required DateTime to,
    String? shopId,
    String? timezone,
    Duration? within,
  }) async {
    try {
      return Right(
        await _localReport.build(
          from: from,
          to: to,
          shopId: shopId,
          timezone: timezone ?? _clock.zone,
          within: within,
        ),
      );
    } catch (_) {
      // Never leak exception text: the screen shows its localized failure.
      return const Left(null);
    }
  }

  @override
  Future<Either<String?, SaleHistoryItem>> getSaleById(String saleId) async {
    try {
      final sale = await _localHistory.byId(saleId);
      return sale == null ? const Left(null) : Right(sale);
    } catch (_) {
      // Never leak exception text: the screen shows its localized failure.
      return const Left(null);
    }
  }
}
