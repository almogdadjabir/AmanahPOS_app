import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/shop_scope.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/approval/presentation/owner_approval_sheet.dart';
import 'package:amana_pos/features/receipt/presentation/receipt_view.dart';
import 'package:amana_pos/features/returns/presentation/return_items_screen.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/features/sales_history/domain/cancel_sale_service.dart';
import 'package:amana_pos/features/sales_history/domain/usecases/sales_history_usecase.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_history_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/cancel_sale_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_detail/sale_detail_parts.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

/// One sale: amount first, who and when, items, totals, returns made.
class SaleDetailScreen extends StatefulWidget {
  final SaleHistoryItem item;

  /// `DbChangeNotifier.changes` and a local re-read of one sale. Both default
  /// to the app's own, so the screen follows sync results (pending -> synced,
  /// rejected, a refund confirmed) while it is open.
  final Stream<Set<String>>? changes;
  final Future<SaleHistoryItem?> Function(String saleId)? reload;

  const SaleDetailScreen({
    super.key,
    required this.item,
    this.changes,
    this.reload,
  });

  /// Pushes the detail screen. When the caller has a [SalesHistoryBloc] it
  /// is handed on so a return can update the list behind.
  static Future<void> open(BuildContext context, SaleHistoryItem item) {
    SalesHistoryBloc? bloc;
    try {
      bloc = context.read<SalesHistoryBloc>();
    } catch (_) {
      bloc = null;
    }
    final screen = SaleDetailScreen(item: item);
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => bloc == null
            ? screen
            : BlocProvider.value(value: bloc, child: screen),
      ),
    );
  }

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  late SaleHistoryItem _sale = widget.item;

  static const _watched = {
    'sales',
    'sale_items',
    'sale_payments',
    'sale_refunds',
  };
  StreamSubscription<Set<String>>? _sub;
  Timer? _timer;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    // A list row is built without its payment parts: read the authoritative
    // sale before anyone concludes the allocations are missing.
    if (_needsPayments)
      WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
    final stream =
        widget.changes ??
        (GetIt.I.isRegistered<DbChangeNotifier>()
            ? GetIt.I<DbChangeNotifier>().changes
            : null);
    _sub = stream?.listen((tables) {
      if (tables.intersection(_watched).isEmpty) return;
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 250), _reload);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  bool get _needsPayments => _sale.id != null && _sale.payments.isEmpty;

  Future<SaleHistoryItem?> _read(String id) async {
    final custom = widget.reload;
    if (custom != null) return custom(id);
    final r = await getIt<SalesHistoryUseCase>().getSaleById(id);
    return r.fold((_) => null, (sale) => sale);
  }

  /// Quiet re-read: a failure or a missing row keeps what is on screen.
  Future<void> _reload() async {
    final id = _sale.id;
    if (id == null) return;
    final gen = ++_gen;
    SaleHistoryItem? fresh;
    try {
      fresh = await _read(id);
    } catch (_) {
      return;
    }
    if (!mounted || gen != _gen || fresh == null) return;
    setState(() => _sale = fresh!);
  }

  Future<void> _copyRef() async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: _sale.displayRef));
    if (!mounted) return;
    GlobalSnackBar.showSuccess(message: context.tr.shCopied);
  }

  Future<void> _share() async {
    await showReceiptSheet(context, _sale.clientSaleId);
  }

  Future<void> _return() async {
    // Returns are decided on the stored parts, never on a half-loaded row.
    if (_needsPayments) await _reload();
    if (!mounted) return;
    if (!await ensureOwnerApproval(context, what: context.tr.oaWhatReturn) ||
        !mounted) {
      return;
    }
    final updated = await ReturnItemsScreen.open(context, _sale);
    if (updated == null || !mounted) return;
    setState(() => _sale = updated);
    try {
      context.read<SalesHistoryBloc>().add(SalesHistoryItemReplaced(updated));
    } catch (_) {}
  }

  bool _justCancelled = false;

  bool get _canCancel =>
      _sale.id != null &&
      (_sale.status == SaleHistoryStatus.completed ||
          _sale.status == SaleHistoryStatus.pending) &&
      _sale.refunds.every((r) => r.isRejected);

  Future<void> _cancel() async {
    final tr = context.tr;
    if (!await ensureOwnerApproval(context, what: tr.oaWhatCancel) ||
        !mounted) {
      return;
    }
    final done = await showCancelSaleSheet(
      context,
      service: getIt<CancelSaleService>(),
      saleId: _sale.id!,
      receipt: _sale.displayRef,
      amount: saleMoney(context, _sale.total),
    );
    if (done != true || !mounted) return;
    final updated = _sale.copyWith(status: SaleHistoryStatus.cancelled);
    setState(() {
      _sale = updated;
      _justCancelled = true;
    });
    GlobalSnackBar.showSuccess(message: tr.cnDone);
    try {
      context.read<SalesHistoryBloc>().add(SalesHistoryItemReplaced(updated));
    } catch (_) {}
  }

  String _paymentValue(BuildContext context) {
    final snap = _sale.bankakSnapshot?.trim() ?? '';
    if (_sale.paymentMethod == 'bankak' && snap.isNotEmpty) {
      final last4 = snap.length > 4 ? snap.substring(snap.length - 4) : snap;
      return context.tr.shBankakAccount(last4);
    }
    return salePaymentName(context, _sale.paymentMethod);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final sale = _sale;

    final failed = sale.status == SaleHistoryStatus.failed;
    final pending =
        !failed &&
        (sale.isOfflinePending || sale.status == SaleHistoryStatus.pending);
    final reason = sale.offlineErrorMessage?.trim() ?? '';

    final cashier = sale.cashierName?.trim() ?? '';
    // One branch: naming it on every sale says nothing.
    final shop = hasMultipleShops(context) ? (sale.shopName?.trim() ?? '') : '';
    final customer = sale.customerName?.trim() ?? '';
    final note = sale.notes?.trim() ?? '';

    return DsPage.pushed(
      title: tr.shTitle,
      showTitle: false,
      trailing: DsPressable(
        onPressed: _share,
        child: DsIcon(
          PhosphorIconsRegular.receipt,
          size: 24,
          color: ds.brand.brandForegroundPrimary,
          semanticLabel: tr.shSwipeReceipt,
        ),
      ),
      dock: sale.canBeReturned
          ? DsDock(
              child: DsButton.primary(
                label: tr.shReturnItems,
                onPressed: _return,
              ),
            )
          : null,
      child: Builder(
        builder: (context) => ListView(
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            DsPage.contentTop(context),
            ds.space.md,
            ds.space.md + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            SaleDetailHero(sale: sale),
            if (pending) SaleBanner(text: tr.shBannerPending),
            if (sale.status == SaleHistoryStatus.cancelled)
              SaleBanner(
                text: _justCancelled
                    ? '${tr.cnCancelled}. ${tr.cnWaiting}'
                    : tr.cnCancelled,
              ),
            if (failed)
              SaleBanner(
                text: reason.isEmpty
                    ? tr.shBannerFailedNoReason
                    : tr.shBannerFailed(reason),
                bad: true,
              ),
            DsFormGroup(
              children: [
                SaleKvRow(
                  label: tr.shReceipt,
                  onTap: _copyRef,
                  valueWidget: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: ds.space.xs,
                      children: [
                        DsText.body(
                          sale.displayRef,
                          color: ds.color.globalForegroundSecondary,
                        ),
                        DsIcon(
                          kSaleCopyIcon,
                          size: 16,
                          color: ds.color.globalForegroundSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (cashier.isNotEmpty)
                  SaleKvRow(label: tr.shCashier, value: cashier),
                if (shop.isNotEmpty) SaleKvRow(label: tr.shShop, value: shop),
                if (customer.isNotEmpty)
                  SaleKvRow(label: tr.shCustomer, value: customer)
                else if (sale.hasUnresolvedCustomer)
                  SaleKvRow(
                    label: tr.shCustomer,
                    value: tr.shCustomerUnavailable,
                  ),
                SaleKvRow(label: tr.shPayment, value: _paymentValue(context)),
                if (note.isNotEmpty) SaleKvRow(label: tr.shNote, value: note),
              ],
            ),
            if (sale.paymentMethod == 'split' || sale.payments.length > 1) ...[
              SaleSectionLabel(tr.shPaymentBreakdown),
              SalePaymentBreakdownCard(sale: sale),
            ],
            SaleSectionLabel(tr.shItemsHeader(sale.items.length)),
            SaleItemsCard(sale: sale),
            DsGap.v(ds.space.sm),
            SaleTotalsCard(sale: sale),
            if (sale.refunds.isNotEmpty) ...[
              SaleSectionLabel(tr.shReturnsHeader),
              SaleRefundsCard(sale: sale),
            ],
            if (sale.refunds.any((r) => !r.isRejected) &&
                sale.status != SaleHistoryStatus.cancelled)
              Padding(
                padding: EdgeInsets.only(top: ds.space.sm),
                child: SaleBanner(text: tr.cnHasRefund),
              ),
            if (_canCancel) ...[
              DsGap.v(ds.space.md),
              SettingsDestructiveRow(label: tr.cnBtn, onTap: _cancel),
            ],
            DsGap.v(ds.space.md),
          ],
        ),
      ),
    );
  }
}
