import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/features/debts/data/debt_reader.dart';
import 'package:amana_pos/features/debts/presentation/customer_picker_sheet.dart';
import 'package:amana_pos/features/pos/domain/sale.dart';
import 'package:amana_pos/features/pos/presentation/widgets/split_payment_sheet.dart';
import 'package:amana_pos/features/pos/domain/split_payment.dart';
import 'package:amana_pos/features/shifts/domain/cash_expectation.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PaymentSelector extends StatelessWidget {
  const PaymentSelector({super.key, required this.paymentMethod, this.padding});

  final String paymentMethod;
  final EdgeInsetsGeometry? padding;

  Future<void> _pickCustomer(
    BuildContext context, {
    bool thenAccount = false,
  }) async {
    final bloc = context.read<PosBloc>();
    final c = await showCustomerPicker(context);
    if (c == null) return;
    bloc.add(PosCustomerSelected(id: c.id, name: c.name));
    if (thenAccount) bloc.add(const PosPaymentMethodChanged('credit'));
  }

  Future<void> _openSplit(
    BuildContext context, {
    required bool bankakReady,
    required bool accountOn,
  }) async {
    final bloc = context.read<PosBloc>();
    final total = Cents.parse(bloc.state.total.toStringAsFixed(2));
    if (total == null || total <= BigInt.zero) return;
    final parts = await showSplitPaymentSheet(
      context,
      total: total,
      bankakReady: bankakReady,
      accountEnabled: accountOn,
      accountCustomer: bloc.state.customerName,
      initial: bloc.state.splitParts,
    );
    if (parts != null) bloc.add(PosSplitConfirmed(parts));
  }

  @override
  Widget build(BuildContext context) {
    final features = getIt<BusinessFeaturesService>();
    return StreamBuilder<BusinessFeatures>(
      stream: features.changes,
      initialData: features.current,
      builder: (context, snap) => _build(
        context,
        snap.data?.splitPayments ?? true,
        snap.data?.onAccount ?? true,
      ),
    );
  }

  Widget _build(BuildContext context, bool splitOn, bool accountOn) {
    final ds = context.ds;
    final isBankak = paymentMethod == 'bankak';
    final isSplit = paymentMethod == 'split';
    final isCredit = paymentMethod == 'credit';
    if ((isSplit && !splitOn) || (isCredit && !accountOn)) {
      // The owner switched it off while it was picked.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.read<PosBloc>().add(const PosPaymentMethodChanged('cash'));
        }
      });
    }

    final bankakAccount = context.select<AuthBloc, String?>((bloc) {
      final account = bloc.state.profile?.bankakAccount?.accountNumber?.trim();
      return account == null || account.isEmpty ? null : account;
    });

    final methods = <(String, String, IconData)>[
      ('cash', context.tr.cash, PhosphorIconsRegular.wallet),
      ('bankak', context.tr.bankak, PhosphorIconsRegular.creditCard),
      if (splitOn)
        ('split', context.tr.spOption, PhosphorIconsRegular.arrowsLeftRight),
      if (accountOn)
        ('credit', context.tr.dtAccount, PhosphorIconsRegular.notebook),
    ];
    final selected = isSplit && splitOn
        ? 'split'
        : isCredit && accountOn
        ? 'credit'
        : (isBankak ? 'bankak' : 'cash');

    return Padding(
      padding:
          padding ??
          EdgeInsetsDirectional.fromSTEB(
            ds.space.md,
            ds.space.md,
            ds.space.md,
            0,
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          DsText.subheadline(
            context.tr.payment,
            color: ds.color.globalForegroundSecondary,
            weight: 600,
          ),
          DsSegmentedControl(
            labelSelectedOnly: true,
            // Names for every method whenever they fit the width.
            showAllLabelsWhenFit: true,
            selectedIndex: methods.indexWhere((m) => m.$1 == selected),
            onChanged: (index) {
              final value = methods[index].$1;
              if (value == 'split') {
                _openSplit(
                  context,
                  bankakReady: bankakAccount != null,
                  accountOn: accountOn,
                );
              } else if (value == 'credit') {
                if (context.read<PosBloc>().state.customerId == null) {
                  _pickCustomer(context, thenAccount: true);
                } else {
                  context.read<PosBloc>().add(
                    const PosPaymentMethodChanged('credit'),
                  );
                }
              } else {
                context.read<PosBloc>().add(PosPaymentMethodChanged(value));
              }
            },
            segments: [for (final m in methods) DsSegment(m.$2, icon: m.$3)],
          ),
          _CustomerRow(onPick: () => _pickCustomer(context)),
          if (isCredit && accountOn)
            const _OwesLine()
          else if (isSplit && splitOn)
            _SplitSummary(
              onEdit: () => _openSplit(
                context,
                bankakReady: bankakAccount != null,
                accountOn: accountOn,
              ),
            )
          else if (isBankak)
            if (bankakAccount != null) ...[
              _BankakReadyRow(account: bankakAccount),
              // The cashier confirms the transfer; nothing verifies it.
              DsText.footnote(
                context.tr.bankakConfirmNote,
                color: ds.color.globalForegroundTertiary,
              ),
            ] else
              const _BankakSetupRow(),
        ],
      ),
    );
  }
}

class _BankakReadyRow extends StatelessWidget {
  const _BankakReadyRow({required this.account});

  final String account;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Row(
      spacing: ds.space.xs,
      children: [
        DsIcon(
          PhosphorIconsRegular.checkCircle,
          size: 16,
          color: ds.color.systemPositiveForegroundPrimary,
        ),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: DsText.footnote(
              context.tr.bankakReadyAccount(account),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              color: ds.color.globalForegroundTertiary,
            ),
          ),
        ),
      ],
    );
  }
}

class _BankakSetupRow extends StatelessWidget {
  const _BankakSetupRow();

  @override
  Widget build(BuildContext context) {
    return DsPressable(
      onPressed: () {
        // Only the owner manages the account, as in App settings.
        if (context.read<AuthBloc>().state.permissions.isOwner) {
          Navigator.of(context).pushNamed(RouteStrings.bankakScreen);
        }
      },
      child: DsInlineAlert.warning(
        message: context.tr.bankakAccountSetupBanner,
      ),
    );
  }
}

class _SplitSummary extends StatelessWidget {
  const _SplitSummary({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final state = context.watch<PosBloc>().state;
    final total = Cents.parse(state.total.toStringAsFixed(2));
    final stale =
        state.splitParts.isEmpty ||
        total == null ||
        !SplitPayment.matches(state.splitParts, total);

    String name(SalePaymentPart p) => switch (p.method) {
      'bankak' => tr.bankak,
      'credit' => tr.dtOnAccount,
      _ => tr.cash,
    };

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: stale
            ? ds.color.systemWarningBackgroundSecondary
            : ds.color.globalBackgroundMuted,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(ds.radius.md),
        ),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.all(ds.space.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.xs,
          children: [
            if (stale)
              DsText.subheadline(tr.spMismatch)
            else
              for (final p in state.splitParts)
                DsAmountRow(
                  label: name(p),
                  value: shiftMoney(Cents.parse(p.amount) ?? BigInt.zero),
                  size: DsAmountSize.subheadline,
                ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: DsPressable(
                onPressed: onEdit,
                child: DsText.footnote(
                  tr.spEdit,
                  color: ds.brand.brandForegroundPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final name = context.select<PosBloc, String?>((b) => b.state.customerName);

    return Row(
      spacing: ds.space.md,
      children: [
        Expanded(
          child: DsText.subheadline(
            name == null ? tr.dtCustomer : '${tr.dtCustomer}: $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            color: ds.color.globalForegroundSecondary,
          ),
        ),
        if (name != null)
          DsPressable(
            onPressed: () =>
                context.read<PosBloc>().add(const PosCustomerCleared()),
            child: DsText.footnote(
              tr.dtClear,
              color: ds.color.globalForegroundSecondary,
            ),
          ),
        DsPressable(
          onPressed: onPick,
          child: DsText.subheadline(
            name == null ? tr.dtAddOptional : tr.dtChange,
            color: ds.brand.brandForegroundPrimary,
            weight: 600,
          ),
        ),
      ],
    );
  }
}

/// "Owes 1,200.00 now. After this sale: 6,200.00."
class _OwesLine extends StatelessWidget {
  const _OwesLine();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final id = context.select<PosBloc, String?>((b) => b.state.customerId);
    final total = Cents.parse(
      context.select<PosBloc, double>((b) => b.state.total).toStringAsFixed(2),
    );
    if (id == null || total == null) return const SizedBox.shrink();

    return FutureBuilder<BigInt>(
      future: getIt<DebtReader>().balance(id),
      builder: (context, snap) {
        final now = snap.data;
        if (now == null) return const SizedBox.shrink();
        return DsInlineAlert.info(
          message: tr.dtOwesNowAfter(shiftMoney(now), shiftMoney(now + total)),
        );
      },
    );
  }
}
