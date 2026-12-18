import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/providers/feature_bloc_providers.dart';
import 'package:amana_pos/features/returns/domain/refund_policy.dart';
import 'package:amana_pos/features/returns/presentation/bloc/returns_bloc.dart';
import 'package:amana_pos/features/returns/presentation/widgets/return_done_sheet.dart';
import 'package:amana_pos/features/returns/presentation/widgets/return_lines_card.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/features/sales_history/domain/usecases/sales_history_usecase.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_detail/sale_detail_parts.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Return flow for one sale: tick lines, set quantities, confirm, done.
class ReturnItemsScreen extends StatelessWidget {
  final SaleHistoryItem sale;

  const ReturnItemsScreen({super.key, required this.sale});

  /// Pushes the return flow for [sale]. Resolves to the refreshed sale when a
  /// return was recorded, or null when the user backed out.
  static Future<SaleHistoryItem?> open(
    BuildContext context,
    SaleHistoryItem sale,
  ) => Navigator.of(context).push<SaleHistoryItem?>(
    MaterialPageRoute<SaleHistoryItem?>(
      builder: (_) => ReturnItemsScreen(sale: sale),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FeatureBlocProviders.returns(child: _ReturnBody(sale: sale));
  }
}

class _ReturnBody extends StatefulWidget {
  final SaleHistoryItem sale;

  const _ReturnBody({required this.sale});

  @override
  State<_ReturnBody> createState() => _ReturnBodyState();
}

class _ReturnBodyState extends State<_ReturnBody> {
  final TextEditingController _reason = TextEditingController();

  /// The picked reason button; [_otherReason] opens the text field.
  int? _reasonIndex;
  static const _otherReason = 3;

  List<String> _reasons(BuildContext context) => [
    context.tr.rtDamaged,
    context.tr.rtWrongItem,
    context.tr.rtChangedMind,
    context.tr.rtOther,
  ];

  String get _notes {
    final i = _reasonIndex;
    if (i == null) return '';
    return i == _otherReason ? _reason.text.trim() : _reasons(context)[i];
  }

  @override
  void initState() {
    super.initState();
    context.read<ReturnsBloc>().add(ReturnsStarted(widget.sale));
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _refund(ReturnsState state) async {
    final tr = context.tr;
    final amount = saleMoney(context, state.refundTotal);
    final method = state.effectiveMethod;
    if (method == null || state.exceedsMethodPart) return;
    FocusScope.of(context).unfocus();
    final ok = await showDsConfirmSheet(
      context,
      title: tr.rtConfirmTitle(amount),
      cancelLabel: tr.cancel,
      message: method == 'cash'
          ? tr.rtConfirmBodyCash(amount)
          : tr.rtConfirmBodyOther(amount, salePaymentName(context, method)),
      confirmLabel: tr.rtConfirmGo,
    );
    if (!ok || !mounted) return;
    context.read<ReturnsBloc>().add(
      ReturnsSubmitted(
        notes: _notes,
        disposition: _reasonIndex == 0 ? 'damaged' : 'restock',
      ),
    );
  }

  Future<void> _onSubmit(BuildContext ctx, ReturnsState state) async {
    if (state.submitStatus == ReturnsSubmitStatus.failure) {
      GlobalSnackBar.showError(message: ctx.tr.rtFailed);
      return;
    }
    final result = state.refundResult;
    if (state.submitStatus != ReturnsSubmitStatus.success || result == null) {
      return;
    }
    final business = ctx.read<AuthBloc>().state.defaultBusiness?.name;
    await showReturnDoneSheet(
      ctx,
      result: result,
      sale: widget.sale,
      businessName: (business?.trim().isNotEmpty ?? false)
          ? business!.trim()
          : 'AmanaPOS',
    );
    if (!mounted) return;

    SaleHistoryItem? refreshed;
    final id = widget.sale.id;
    if (id != null) {
      final res = await getIt<SalesHistoryUseCase>().getSaleById(id);
      refreshed = res.fold((_) => null, (s) => s);
    }
    refreshed ??= widget.sale.copyWith(
      status: result.isFullRefund
          ? SaleHistoryStatus.refunded
          : SaleHistoryStatus.partialRefund,
    );
    if (!mounted) return;
    Navigator.of(context).pop(refreshed);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final sale = widget.sale;

    return BlocConsumer<ReturnsBloc, ReturnsState>(
      listenWhen: (p, c) => p.submitStatus != c.submitStatus,
      listener: _onSubmit,
      builder: (context, state) {
        final bloc = context.read<ReturnsBloc>();
        final loading = state.submitStatus == ReturnsSubmitStatus.loading;
        final hasSel = state.hasSelection;
        final customer = sale.customerName?.trim() ?? '';
        final plan = state.plan;
        final blocked = plan?.block;
        final method = state.effectiveMethod;
        final over = state.exceedsMethodPart;
        final canRefund = hasSel && !loading && method != null && !over;

        return DsPage.pushed(
          title: tr.rtTitle,
          onBack: loading ? () {} : null,
          dock: DsDock(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.xs,
              children: [
                if (hasSel && blocked == null)
                  DsText.footnote(
                    tr.rtFooter,
                    align: TextAlign.center,
                    color: ds.color.globalForegroundTertiary,
                  ),
                DsButton.primary(
                  label: hasSel
                      ? tr.rtRefundButton(saleMoney(context, state.refundTotal))
                      : tr.rtPickItems,
                  isLoading: loading,
                  onPressed: canRefund ? () => _refund(state) : null,
                ),
              ],
            ),
          ),
          child: Builder(
            builder: (context) => ListView(
              clipBehavior: Clip.none,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                _MiniSale(
                  sale: sale,
                  subtitle: customer.isEmpty
                      ? saleWhen(context, sale.createdAt)
                      : '${saleWhen(context, sale.createdAt)} · $customer',
                ),
                if (blocked != null) ...[
                  DsGap.v(ds.space.sm),
                  DsInlineAlert.warning(
                    message: switch (blocked) {
                      RefundBlock.onAccount => tr.rtBlockedOnAccount,
                      RefundBlock.unsupportedMethod => tr.rtBlockedMethod,
                      RefundBlock.allocationsUnavailable => tr.rtBlockedParts,
                    },
                  ),
                ],
                _SectionRow(
                  title: tr.rtItemsToReturn,
                  action: hasSel ? tr.rtClear : tr.rtSelectAll,
                  onAction: () {
                    if (hasSel) {
                      // Clear everything that is selected.
                      for (final id in state.selected.keys.toList()) {
                        bloc.add(ReturnsLineToggled(id));
                      }
                    } else {
                      bloc.add(const ReturnsAllToggled());
                    }
                  },
                ),
                ReturnLinesCard(
                  sale: sale,
                  selected: state.selected,
                  onToggle: (id) => bloc.add(ReturnsLineToggled(id)),
                  onQuantity: (id, q) =>
                      bloc.add(ReturnsQuantityChanged(id, q)),
                ),
                SaleSectionLabel(tr.rtWhy),
                Wrap(
                  spacing: ds.space.xs,
                  runSpacing: ds.space.xs,
                  children: [
                    for (final (i, label) in _reasons(context).indexed)
                      DsChip.common(
                        label,
                        selected: _reasonIndex == i,
                        onTap: () => setState(
                          () => _reasonIndex = _reasonIndex == i ? null : i,
                        ),
                      ),
                  ],
                ),
                if (_reasonIndex == 0) ...[
                  DsGap.v(ds.space.sm),
                  DsInlineAlert.info(message: tr.rtDamagedNote),
                ],
                if (_reasonIndex == _otherReason) ...[
                  DsGap.v(ds.space.sm),
                  DsFormGroup(
                    children: [
                      DsFormRow(
                        label: tr.rtReason,
                        labelWidth: 90,
                        child: DsRowTextField(
                          controller: _reason,
                          hint: tr.rtOptional,
                          textInputAction: TextInputAction.done,
                        ),
                      ),
                    ],
                  ),
                ],
                DsGap.v(ds.space.md),
                if (plan != null && plan.needsChoice) ...[
                  SaleSectionLabel(tr.rtPickMethod),
                  DsText.footnote(
                    tr.rtPickMethodHint,
                    color: ds.color.globalForegroundSecondary,
                  ),
                  DsGap.v(ds.space.xs),
                  Wrap(
                    spacing: ds.space.xs,
                    runSpacing: ds.space.xs,
                    children: [
                      for (final o in plan.options)
                        DsChip.common(
                          tr.rtMethodLeft(
                            salePaymentName(context, o.method),
                            saleMoney(
                              context,
                              (o.remainingCents ?? BigInt.zero).toInt() / 100,
                            ),
                          ),
                          selected: state.method == o.method,
                          onTap: () => bloc.add(ReturnsMethodChosen(o.method)),
                        ),
                    ],
                  ),
                  if (over && method != null) ...[
                    DsGap.v(ds.space.sm),
                    DsInlineAlert.negative(
                      message: tr.rtMethodOver(
                        salePaymentName(context, method),
                      ),
                    ),
                  ],
                  DsGap.v(ds.space.md),
                ],
                if (blocked == null && method != null)
                  DsFormGroup(
                    children: [
                      SaleKvRow(
                        label: tr.rtMoneyBack,
                        value: method == 'cash'
                            ? tr.rtCashDrawer
                            : salePaymentName(context, method),
                      ),
                    ],
                  ),
                DsGap.v(ds.space.md),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniSale extends StatelessWidget {
  final SaleHistoryItem sale;
  final String subtitle;

  const _MiniSale({required this.sale, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: ds.color.globalBackgroundElevated,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(ds.radius.lg),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: ds.space.md,
          vertical: ds.space.sm,
        ),
        child: Row(
          spacing: ds.space.sm,
          children: [
            SalePaymentTile(method: sale.paymentMethod, size: 40),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: DsText.callout(
                      sale.displayRef,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DsText.footnote(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    color: ds.color.globalForegroundTertiary,
                  ),
                ],
              ),
            ),
            DsAmount(
              value: saleNumber(sale.total),
              unit: context.tr.shUnit,
              size: DsAmountSize.body,
              singleLine: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionRow extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onAction;

  const _SectionRow({
    required this.title,
    required this.action,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.md,
        ds.space.lg,
        ds.space.md,
        ds.space.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: DsText.footnote(
              title,
              color: ds.color.globalForegroundTertiary,
            ),
          ),
          DsPressable(
            onPressed: onAction,
            child: DsText.subheadline(
              action,
              color: ds.brand.brandForegroundPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
