import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_purchases.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_style.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

import '../domain/debt.dart';
import 'debt_action_sheet.dart';
import 'debts_scope.dart';

/// "12,500" from cents.
String debtNumber(BigInt cents) => saleNumber(cents.toDouble() / 100);

/// What the customer owes now, with the actions on it.
class CustomerDebtCard extends StatelessWidget {
  const CustomerDebtCard({
    super.key,
    required this.customerId,
    required this.balance,
    required this.since,
    required this.canWriteOff,
    this.onRemind,
  });

  final String customerId;
  final BigInt balance;

  /// Oldest sale not yet paid off.
  final DateTime? since;
  final bool canWriteOff;

  /// Null when there is no number to write to.
  final VoidCallback? onRemind;

  void _open(BuildContext context, DebtSheetMode mode) => showDebtActionSheet(
    context,
    service: buildDebtService(context),
    mode: mode,
    customerId: customerId,
    balance: balance,
  );

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final from = since;
    final title = from == null
        ? tr.dtOwesNow
        : tr.cuOwesNowDays(getIt<BusinessClock>().daysAgo(from));

    return DecoratedBox(
      decoration: customerCardDecoration(context),
      child: Padding(
        padding: EdgeInsetsDirectional.all(ds.space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.xs2,
          children: [
            CustomerText(
              title,
              size: 15,
              color: ds.color.globalForegroundSecondary,
            ),
            CustomerAmount(
              value: debtNumber(balance),
              unit: tr.shUnit,
              size: 28,
              unitSize: 14,
              color: ds.color.systemNegativeBackgroundPrimary,
            ),
            DsGap.v(ds.space.xs),
            Row(
              spacing: ds.space.xs,
              children: [
                Expanded(
                  child: CustomerButton(
                    label: tr.dtReceive,
                    onPressed: () => _open(context, DebtSheetMode.receive),
                  ),
                ),
                if (canWriteOff)
                  Expanded(
                    child: CustomerButton(
                      quiet: true,
                      label: tr.dtWriteOff,
                      onPressed: () => _open(context, DebtSheetMode.writeOff),
                    ),
                  ),
              ],
            ),
            if (onRemind != null)
              CustomerLink(
                icon: PhosphorIconsRegular.whatsappLogo,
                label: tr.cuReminder,
                onPressed: onRemind!,
              ),
          ],
        ),
      ),
    );
  }
}

/// Payments and write-offs. The sales on account are in the purchases list.
class CustomerPaymentsList extends StatelessWidget {
  const CustomerPaymentsList({super.key, required this.ledger});

  final List<DebtLedgerEntry> ledger;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final rows = [
      for (final e in ledger)
        if (e.kind != DebtLedgerKind.sale) e,
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    String title(DebtLedgerEntry e) => e.kind == DebtLedgerKind.writeoff
        ? tr.dtLedgerWriteOff
        : e.method == 'bankak'
        ? tr.cuPaidBankak
        : tr.cuPaidCash;

    String subtitle(DebtLedgerEntry e) {
      if (e.rejected) return tr.dtRejected;
      final date = customerWhen(context, e.at);
      final by = e.userName?.trim() ?? '';
      return by.isEmpty ? date : tr.cuByUser(date, by);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomerSectionHeader(tr.cuPayments),
        CustomerCard(
          children: [
            for (final e in rows)
              CustomerRowTile(
                title: title(e),
                subtitle: subtitle(e),
                trailing: Directionality(
                  textDirection: TextDirection.ltr,
                  child: CustomerText(
                    debtNumber(e.amount),
                    size: 16,
                    color: e.rejected
                        ? ds.color.globalForegroundTertiary
                        : ds.color.systemPositiveForegroundPrimary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
