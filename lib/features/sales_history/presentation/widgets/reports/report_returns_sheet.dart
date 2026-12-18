import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/features/sales_history/domain/usecases/sales_history_usecase.dart';
import 'package:amana_pos/features/sales_history/presentation/sale_detail_screen.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_links.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_payment_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_text.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

/// The returns given in the period, one row each, newest first. A return
/// belongs to the day it was given, so it can sit under a sale from another
/// day: tapping a row opens that sale.
Future<void> showReportReturnsSheet(
  BuildContext context, {
  required DateTime from,
  required DateTime to,
  required String currency,
  String? shopId,
  String? tenantId,
}) {
  return showAdaptivePanel<void>(
    context,
    builder: (_) => _ReturnsSheet(
      load: loadReportRefunds(
        from: from,
        to: to,
        shopId: shopId,
        tenantId: tenantId,
      ),
      currency: currency,
    ),
  );
}

class _ReturnsSheet extends StatelessWidget {
  const _ReturnsSheet({required this.load, required this.currency});

  final Future<List<ReportRefund>?> load;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final unit = reportUnit(tr, currency);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          DsText.headline(tr.rpReturnsListTitle, align: TextAlign.center),
          DsText.footnote(
            tr.rpReturnsListSub,
            align: TextAlign.center,
            color: ds.color.globalForegroundSecondary,
          ),
          Flexible(
            child: FutureBuilder<List<ReportRefund>?>(
              future: load,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox.shrink();
                }
                final rows = snap.data;
                if (rows == null) {
                  return DsText.callout(
                    tr.rpReturnsListFailed,
                    align: TextAlign.center,
                  );
                }
                return ListView(
                  shrinkWrap: true,
                  children: [
                    for (final r in rows)
                      DsPressable(
                        onPressed: () => _open(context, r.saleId),
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: ds.space.xs),
                          child: Row(
                            spacing: ds.space.xs,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    DsText.callout(
                                      (r.receipt ?? '').isEmpty
                                          ? tr.rpReturnOfSaleNoNumber
                                          : tr.rpReturnOfSale(r.receipt!),
                                    ),
                                    DsText.footnote(
                                      '${_when(context, r.at)} · '
                                      '${salePaymentName(context, r.method)}',
                                      color: ds.color.globalForegroundSecondary,
                                    ),
                                  ],
                                ),
                              ),
                              DsText.callout(
                                '${signedMoney(context, -r.cents / 100)} $unit',
                                color: ds.color.systemNegativeForegroundPrimary,
                              ),
                              DsIcon(
                                PhosphorIconsRegular.caretRight,
                                size: 14,
                                color: ds.color.globalForegroundDisabled,
                                mirrorInRtl: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static String _when(BuildContext context, String at) {
    final d = DateTime.tryParse(at);
    return d == null ? '' : saleWhen(context, d);
  }

  Future<void> _open(BuildContext context, String saleId) async {
    final res = await getIt<SalesHistoryUseCase>().getSaleById(saleId);
    final sale = res.fold((_) => null, (s) => s);
    if (sale == null || !context.mounted) return;
    await SaleDetailScreen.open(context, sale);
  }
}
