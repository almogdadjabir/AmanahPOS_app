import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/features/business_features.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../data/debt_reader.dart';
import '../domain/debt.dart';
import 'debt_action_sheet.dart';
import 'debts_scope.dart';

/// Balance, actions and ledger of one customer. Shows nothing while On account
/// is switched off, or while the customer has never had a debt record.
class CustomerDebtSection extends StatelessWidget {
  const CustomerDebtSection({
    super.key,
    required this.customerId,
    required this.canWriteOff,
  });

  final String customerId;
  final bool canWriteOff;

  @override
  Widget build(BuildContext context) {
    final features = getIt<BusinessFeaturesService>();
    return StreamBuilder<BusinessFeatures>(
      stream: features.changes,
      initialData: features.current,
      builder: (context, snap) {
        if (!(snap.data?.onAccount ?? true)) return const SizedBox.shrink();
        return _Body(customerId: customerId, canWriteOff: canWriteOff);
      },
    );
  }
}

class _Body extends StatefulWidget {
  const _Body({required this.customerId, required this.canWriteOff});

  final String customerId;
  final bool canWriteOff;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  // Created once (and again only for another customer). Building them in
  // build() re-subscribed and re-ran both queries on every parent rebuild.
  late Stream<List<DebtLedgerEntry>> _ledger;
  late Stream<BigInt> _balance;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(_Body old) {
    super.didUpdateWidget(old);
    if (old.customerId != widget.customerId) _open();
  }

  void _open() {
    final reader = getIt<DebtReader>();
    _ledger = reader.watchLedger(widget.customerId);
    _balance = reader.watchBalance(widget.customerId);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<DebtLedgerEntry>>(
      stream: _ledger,
      builder: (context, ledgerSnap) {
        final ledger = ledgerSnap.data ?? const <DebtLedgerEntry>[];
        return StreamBuilder<BigInt>(
          stream: _balance,
          builder: (context, balSnap) {
            final balance = balSnap.data ?? BigInt.zero;
            if (ledger.isEmpty && balance == BigInt.zero) {
              return const SizedBox.shrink();
            }
            return _Content(
              customerId: widget.customerId,
              canWriteOff: widget.canWriteOff,
              balance: balance,
              ledger: ledger,
            );
          },
        );
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.customerId,
    required this.canWriteOff,
    required this.balance,
    required this.ledger,
  });

  final String customerId;
  final bool canWriteOff;
  final BigInt balance;
  final List<DebtLedgerEntry> ledger;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final owes = balance > BigInt.zero;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final fmt = DateFormat.yMMMd(locale).add_Hm();

    String label(DebtLedgerEntry e) => switch (e.kind) {
      DebtLedgerKind.sale => tr.dtLedgerSale,
      DebtLedgerKind.payment => tr.dtLedgerPayment(
        e.method == 'bankak' ? tr.bankak : tr.cash,
      ),
      DebtLedgerKind.writeoff => tr.dtLedgerWriteOff,
    };

    Color amountColor(DebtLedgerEntry e) => e.rejected
        ? ds.color.globalForegroundTertiary
        : e.adds
        ? ds.color.systemNegativeForegroundPrimary
        : ds.color.systemPositiveForegroundPrimary;

    return Padding(
      padding: EdgeInsetsDirectional.only(top: ds.space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: ds.color.globalBackgroundElevated,
              borderRadius: BorderRadius.circular(ds.radius.xl),
              boxShadow: DsEffects.shadowDefault(ds.color.shadowDefault),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.all(ds.space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: ds.space.xs2,
                children: [
                  DsText.subheadline(
                    tr.dtOwesNow,
                    color: ds.color.globalForegroundSecondary,
                  ),
                  DsAmount(
                    value: shiftMoney(balance),
                    size: DsAmountSize.title2,
                    align: DsAmountAlign.start,
                    color: owes
                        ? ds.color.systemNegativeForegroundPrimary
                        : ds.color.systemPositiveForegroundPrimary,
                  ),
                  DsText.footnote(
                    tr.dtFromPhone,
                    color: ds.color.globalForegroundTertiary,
                  ),
                  if (owes) ...[
                    DsGap.v(ds.space.xs),
                    Row(
                      spacing: ds.space.xs,
                      children: [
                        Expanded(
                          child: DsButton.primary(
                            label: tr.dtReceive,
                            size: DsButtonSize.md,
                            onPressed: () => showDebtActionSheet(
                              context,
                              service: buildDebtService(context),
                              mode: DebtSheetMode.receive,
                              customerId: customerId,
                              balance: balance,
                            ),
                          ),
                        ),
                        if (canWriteOff)
                          Expanded(
                            child: DsButton.secondary(
                              label: tr.dtWriteOff,
                              size: DsButtonSize.md,
                              onPressed: () => showDebtActionSheet(
                                context,
                                service: buildDebtService(context),
                                mode: DebtSheetMode.writeOff,
                                customerId: customerId,
                                balance: balance,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (ledger.isNotEmpty)
            DsList(
              header: DsListHeader(title: tr.dtHistory),
              hasBackground: true,
              hasDivider: true,
              children: [
                for (final e in ledger)
                  DsListItem(
                    trailing: Directionality(
                      textDirection: TextDirection.ltr,
                      child: DsText.callout(
                        '${e.adds ? '+' : '-'}${shiftMoney(e.amount)}',
                        color: amountColor(e),
                      ),
                    ),
                    child: DsListText.twoLine(
                      label(e),
                      twoLineType: DsListTextTwoLineType.labelText,
                      subtitle: e.rejected
                          ? tr.dtRejected
                          : fmt.format(
                              getIt<BusinessClock>().toBusinessWallTime(e.at),
                            ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
