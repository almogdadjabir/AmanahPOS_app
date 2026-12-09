import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/cart/presentation/cart_line.dart';
import 'package:amana_pos/features/cart/presentation/payment_selector.dart';
import 'package:amana_pos/features/cart/presentation/totals_section.dart';
import 'package:amana_pos/features/pos/domain/tax_config.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/widgets/sale_receipt_sheet.dart';
import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExpandedCart extends StatelessWidget {
  const ExpandedCart({
    super.key,
    required this.onCollapse,
    required this.onCheckout,
  });

  final VoidCallback onCollapse;
  final VoidCallback onCheckout;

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
      businessName: businessName,
      subtotal: state.lastSubtotal,
      taxAmount: state.lastTaxAmount,
      taxName: state.lastTaxName,
      taxRateLabel: formatTaxRate(state.lastTaxRate),
      taxInclusive: state.lastTaxInclusive,
    );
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

          final ds = context.ds;

          return DsOverlay(
            title: context.tr.cart,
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
                    : context.tr.completeSale,
                isLoading: isLoading,
                onPressed: isLoading ? null : onCheckout,
              ),
            ],
            child: SingleChildScrollView(
              padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DsText.subheadline(
                    context.tr.itemCount(state.itemCount),
                    color: ds.color.globalForegroundTertiary,
                    align: TextAlign.center,
                  ),
                  DsGap.v(ds.space.sm),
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
                ],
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
