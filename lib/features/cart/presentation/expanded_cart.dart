import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/cart/presentation/cart_line.dart';
import 'package:amana_pos/features/cart/presentation/cash_tender.dart';
import 'package:amana_pos/features/cart/presentation/payment_selector.dart';
import 'package:amana_pos/features/cart/presentation/totals_section.dart';
import 'package:amana_pos/features/pos/domain/tax_config.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/widgets/sale_receipt_sheet.dart';
import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExpandedCart extends StatefulWidget {
  const ExpandedCart({
    super.key,
    required this.onCollapse,
    required this.onCheckout,
  });

  final VoidCallback onCollapse;
  final VoidCallback onCheckout;

  @override
  State<ExpandedCart> createState() => _ExpandedCartState();
}

class _ExpandedCartState extends State<ExpandedCart> {
  /// What the cashier typed as received; display-only, never sent.
  CashTender? _tender;

  VoidCallback get onCollapse => widget.onCollapse;
  VoidCallback get onCheckout => widget.onCheckout;

  Future<void> _confirmClearCart(BuildContext context) async {
    final bloc = context.read<PosBloc>();
    final tr = context.tr;

    final shouldClear = await showDsConfirmSheet(
      context,
      title: tr.clearCartQuestion,
      message: tr.clearCartDescription,
      confirmLabel: tr.clear,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );

    if (shouldClear) {
      bloc.add(const PosClearCart());
      onCollapse();
    }
  }

  void _showReceiptSheet(BuildContext context, PosState state) {
    final authState = context.read<AuthBloc>().state;

    final businessName =
        authState.defaultBusiness?.name ??
        authState.profile?.fullName ??
        'AmanaPOS';

    SaleReceiptSheet.show(
      context,
      receiptNumber: state.lastReceiptNumber,
      clientSaleId: state.lastClientSaleId ?? '',
      items: state.lastCartSnapshot,
      total: state.lastTotal,
      paymentMethod: state.lastPaymentMethod,
      isOffline: state.lastSaleWasOffline,
      cashReceivedCents: _tender?.receivedCents,
      splitParts: state.lastSplitParts,
      businessName: businessName,
      subtotal: state.lastSubtotal,
      taxAmount: state.lastTaxAmount,
      taxName: state.lastTaxName,
      taxRateLabel: formatTaxRate(state.lastTaxRate),
      taxInclusive: state.lastTaxInclusive,
    );
    // The next sale starts without the previous customer's cash.
    _tender = null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PosBloc, PosState>(
      listenWhen: (prev, curr) =>
          prev.submitStatus != curr.submitStatus &&
          curr.submitStatus == PosSubmitStatus.success,
      listener: (context, state) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) {
            _showReceiptSheet(context, state);
          }
        });
      },
      child: BlocBuilder<PosBloc, PosState>(
        buildWhen: (prev, curr) =>
            prev.items != curr.items ||
            prev.paymentMethod != curr.paymentMethod ||
            prev.customerId != curr.customerId ||
            prev.saleDiscount != curr.saleDiscount ||
            prev.submitStatus != curr.submitStatus ||
            prev.taxConfig != curr.taxConfig,
        builder: (context, state) {
          final isLoading = state.submitStatus == PosSubmitStatus.loading;
          final dueCents =
              Cents.parse(state.total.toStringAsFixed(2)) ?? BigInt.zero;
          // An amount received below the total cannot finish a cash sale.
          // Only a tender typed against this very total counts; the section
          // is gone when the method is not cash, so the amount goes with it.
          final blockedByTender =
              state.paymentMethod == 'cash' &&
              _tender != null &&
              _tender!.dueCents == dueCents &&
              !_tender!.enough;

          final ds = context.ds;

          return DsOverlay(
            blurActions: true,
            title: context.tr.cart,
            subtitle: context.tr.itemCount(state.itemCount),
            leading: isLoading
                ? null
                : DsButton.ghost(
                    label: context.tr.clear,
                    isDestructive: true,
                    onPressed: () => _confirmClearCart(context),
                  ),
            trailing: DsButton.ghost(
              label: context.tr.done,
              onPressed: onCollapse,
            ),
            actions: [
              DsButton.primary(
                label: state.paymentMethod == 'credit'
                    ? context.tr.dtChargeAccount(
                        shiftMoney(
                          Cents.parse(state.total.toStringAsFixed(2)) ??
                              BigInt.zero,
                        ),
                      )
                    : context.tr.completeSaleAmount(
                        '${AppFormat.money(state.total)} ${context.tr.shUnit}',
                      ),
                isLoading: isLoading,
                onPressed: isLoading || blockedByTender ? null : onCheckout,
              ),
            ],
            child: Builder(
              builder: (context) => SingleChildScrollView(
                // Rows scroll under the blurred checkout dock; its height
                // arrives as the bottom padding.
                padding: EdgeInsetsDirectional.fromSTEB(
                  ds.space.md,
                  0,
                  ds.space.md,
                  MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: DsMotion.fade,
                      alignment: AlignmentDirectional.topStart,
                      child: Column(
                        children: [
                          for (var i = 0; i < state.items.length; i++) ...[
                            if (i > 0) const _LineDivider(),
                            CartLine(
                              key: ValueKey(state.items[i].product.id ?? i),
                              item: state.items[i],
                            ),
                          ],
                        ],
                      ),
                    ),
                    PaymentSelector(
                      paymentMethod: state.paymentMethod,
                      padding: EdgeInsetsDirectional.only(top: ds.space.md),
                    ),
                    TotalsSection(
                      state: state,
                      padding: EdgeInsetsDirectional.only(top: ds.space.md),
                    ),
                    if (state.paymentMethod == 'cash' && dueCents > BigInt.zero)
                      CashTenderSection(
                        dueCents: dueCents,
                        padding: EdgeInsetsDirectional.only(top: ds.space.md),
                        onChanged: (t) {
                          if (mounted) setState(() => _tender = t);
                        },
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LineDivider extends StatelessWidget {
  const _LineDivider();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Padding(
      padding: EdgeInsetsDirectional.only(start: ds.space(52)),
      child: const DsDivider(),
    );
  }
}
