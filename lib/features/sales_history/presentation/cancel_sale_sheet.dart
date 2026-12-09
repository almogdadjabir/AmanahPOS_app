import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/features/sales_history/domain/cancel_sale_service.dart';
import 'package:flutter/widgets.dart';

/// Asks "Cancel this sale?" and does it. Returns true when the sale was
/// cancelled, false/null when kept.
Future<bool?> showCancelSaleSheet(
  BuildContext context, {
  required CancelSaleService service,
  required String saleId,
  required String receipt,
  required String amount,
}) => showAdaptivePanel<bool>(
  context,
  builder: (_) => CancelSaleSheet(
    service: service,
    saleId: saleId,
    receipt: receipt,
    amount: amount,
  ),
);

class CancelSaleSheet extends StatefulWidget {
  const CancelSaleSheet({
    super.key,
    required this.service,
    required this.saleId,
    required this.receipt,
    required this.amount,
  });

  final CancelSaleService service;
  final String saleId;
  final String receipt;
  final String amount;

  @override
  State<CancelSaleSheet> createState() => _CancelSaleSheetState();
}

class _CancelSaleSheetState extends State<CancelSaleSheet> {
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final tr = context.tr;
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await widget.service.cancel(
        saleId: widget.saleId,
        reason: _reason.text,
      );
      if (!mounted) return;
      switch (r) {
        case CancelOutcome.done:
          navigator.pop(true);
        case CancelOutcome.hasRefunds:
          setState(() {
            _busy = false;
            _error = tr.cnHasRefund;
          });
        case CancelOutcome.notAllowed || CancelOutcome.notFound:
          setState(() {
            _busy = false;
            _error = tr.cnGone;
          });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tr.cnErr;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return SingleChildScrollView(
      padding: EdgeInsets.all(ds.space.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          DsText.headline(tr.cnTitle, align: TextAlign.center),
          DsFormGroup(
            children: [
              DsFormRow(
                label: tr.cnReceipt,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: DsText.body(widget.receipt),
                ),
              ),
              DsFormRow(
                label: tr.cnAmount,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: DsText.body(widget.amount),
                ),
              ),
              DsFormRow(
                label: tr.cnReason,
                child: DsRowTextField(
                  controller: _reason,
                  hint: tr.cnReasonHint,
                ),
              ),
            ],
          ),
          DsText.subheadline(
            tr.cnBody,
            color: ds.color.globalForegroundSecondary,
          ),
          if (_error != null)
            DsText.subheadline(
              _error!,
              color: ds.color.systemNegativeForegroundPrimary,
            ),
          Row(
            spacing: ds.space.sm,
            children: [
              Expanded(
                child: DsButton.neutral(
                  label: tr.cnKeep,
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
              ),
              Expanded(
                child: DsButton.primary(
                  label: tr.cnConfirm,
                  isDestructive: true,
                  isLoading: _busy,
                  onPressed: _busy ? null : _confirm,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
