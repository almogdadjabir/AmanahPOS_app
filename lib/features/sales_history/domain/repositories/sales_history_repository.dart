import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:fpdart/fpdart.dart';

abstract class SalesHistoryRepository {
  Future<Either<String?, SalesHistoryPage>> getSalesPage({
    required int page,
    int pageSize,
    String? search,
    String? shopId,
    String? status,
    String? paymentMethod,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool onlyUnsynced,
  });

  Future<Either<String?, SaleHistoryItem>> getSaleById(String saleId);

  Future<Either<String?, SalesReport>> getSalesReport({
    required DateTime from,
    required DateTime to,
    String? shopId,
    String? timezone,
    Duration? within,
  });
}
