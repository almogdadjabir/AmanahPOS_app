import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_purchases.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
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
    this.customerName = '',
    this.enabled = true,
    this.onRemind,
  });

  final String customerId;
  final String customerName;

  /// False while the balance could not be verified: it is shown as last known
  /// and no payment or write-off can start from it.
  final bool enabled;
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
    customerName: customerName,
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
      decoration: kitCardDecoration(context),
      child: Padding(
        padding: EdgeInsetsDirectional.all(ds.space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space.xs2,
          children: [
            KitText(title, size: 15, color: ds.color.globalForegroundSecondary),
            KitAmount(
              value: debtNumber(balance),
              unit: tr.shUnit,
              size: 28,
              unitSize: 14,
              color: ds.color.systemNegativeBackgroundPrimary,
            ),
            DsGap.v(ds.space.xs),
            if (!enabled)
              DsText.footnote(
                tr.dtBalancePaused,
                color: ds.color.globalForegroundSecondary,
              )
            else
              Row(
                spacing: ds.space.xs,
                children: [
                  Expanded(
                    child: KitButton(
                      label: tr.dtReceive,
                      onPressed: () => _open(context, DebtSheetMode.receive),
                    ),
                  ),
                  if (canWriteOff)
                    Expanded(
                      child: KitButton(
                        quiet: true,
                        label: tr.dtWriteOff,
                        onPressed: () => _open(context, DebtSheetMode.writeOff),
                      ),
                    ),
                ],
              ),
            if (enabled && onRemind != null)
              KitLink(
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

/// The customer's account statement: every sale on account, payment and
/// write-off on this phone, newest first, each with the balance it left.
/// Words say what happened; the sign alone never does.
class CustomerStatementList extends StatelessWidget {
  const CustomerStatementList({super.key, required this.ledger});

  final List<DebtLedgerEntry> ledger;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    if (ledger.isEmpty) return const SizedBox.shrink();

    String title(DebtLedgerEntry e) => switch (e.kind) {
      DebtLedgerKind.sale => tr.dtStmtSale,
      DebtLedgerKind.writeoff => tr.dtStmtWriteOff,
      DebtLedgerKind.payment => tr.dtStmtPayment(
        e.method == 'bankak' ? tr.bankak : tr.cash,
      ),
    };

    String subtitle(DebtLedgerEntry e) {
      final date = customerWhen(context, e.at);
      final by = e.userName?.trim() ?? '';
      final base = by.isEmpty ? date : tr.cuByUser(date, by);
      if (e.rejected) return '$base · ${tr.dtRejected}';
      final receipt = e.receiptNumber?.trim() ?? '';
      final extra = [
        if (receipt.isNotEmpty) '#$receipt',
        if (e.note.trim().isNotEmpty) e.note.trim(),
      ].join(' · ');
      return extra.isEmpty ? base : '$base · $extra';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSectionHeader(tr.dtStatement),
        KitCard(
          children: [
            for (final e in ledger)
              KitRow(
                title: title(e),
                subtitle: subtitle(e),
                trailing: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: KitText(
                        e.rejected
                            ? debtNumber(e.amount)
                            : '${e.adds ? '+' : '−'}${debtNumber(e.amount)}',
                        size: 16,
                        color: e.rejected
                            ? ds.color.globalForegroundTertiary
                            : e.adds
                            ? ds.color.systemNegativeBackgroundPrimary
                            : ds.color.systemPositiveForegroundPrimary,
                      ),
                    ),
                    if (e.balanceAfter != null)
                      KitText(
                        tr.dtStmtBalance(debtNumber(e.balanceAfter!)),
                        size: 12,
                        color: ds.color.globalForegroundSecondary,
                      ),
                  ],
                ),
              ),
          ],
        ),
        Padding(
          padding: EdgeInsets.only(top: ds.space.xs),
          child: DsText.footnote(
            tr.dtStmtScope,
            color: ds.color.globalForegroundTertiary,
          ),
        ),
      ],
    );
  }
}
