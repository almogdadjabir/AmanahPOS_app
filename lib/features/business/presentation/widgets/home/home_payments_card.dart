import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_card.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_format.dart';
import 'package:amana_pos/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// Payment split: one segment and one row per method (cash amber,
/// Bankak indigo, everything else neutral). Percentages add up to 100.
class HomePaymentsCard extends StatelessWidget {
  final TodaySalesSummary today;

  const HomePaymentsCard({super.key, required this.today});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final rows = _rows(tr, ds.color);
    final percents = _percents(rows.map((r) => r.amount).toList());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionLabel(tr.homePayments),
        HomeCard(
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            ds.space.md,
            ds.space.md,
            ds.space.xs2,
          ),
          child: Column(
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ds.radius.full),
                  child: SizedBox(
                    height: ds.space.xs,
                    child: percents.every((p) => p == 0)
                        ? ColoredBox(color: ds.color.globalBackgroundMuted)
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < rows.length; i++)
                                if (percents[i] > 0) ...[
                                  if (i > 0 &&
                                      percents.take(i).any((p) => p > 0))
                                    SizedBox(width: ds.space.xs2),
                                  Expanded(
                                    flex: percents[i],
                                    child: ColoredBox(color: rows[i].color),
                                  ),
                                ],
                            ],
                          ),
                  ),
                ),
              ),
              DsGap.v(ds.space.xs),
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) HomeHairline(indent: ds.space.lg),
                _PayRow(
                  color: rows[i].color,
                  label: rows[i].label,
                  amount: rows[i].amount,
                  percent: percents[i],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Cash and Bankak always show; other methods only when they have sales.
  List<_Pay> _rows(AppLocalizations tr, DsColors colors) {
    final breakdown = today.paymentBreakdown;
    double of(String m) {
      for (final e in breakdown) {
        if (e.method == m) return e.amount;
      }
      return m == 'cash' ? today.cashAmount : today.bankakAmount;
    }

    final rows = <_Pay>[
      _Pay(tr.cash, of('cash'), colors.accentOrangeBackgroundPrimary),
      _Pay(tr.bankak, of('bankak'), colors.accentVioletBackgroundPrimary),
    ];

    for (final e in breakdown) {
      if (e.method == 'cash' || e.method == 'bankak' || e.amount <= 0) continue;
      rows.add(
        _Pay(_label(tr, e.method), e.amount, colors.globalForegroundTertiary),
      );
    }

    // Older servers send no breakdown: fold the rest into one row.
    if (breakdown.isEmpty && today.otherAmount > 0) {
      rows.add(
        _Pay(
          tr.homePayOther,
          today.otherAmount,
          colors.globalForegroundTertiary,
        ),
      );
    }
    return rows;
  }

  String _label(AppLocalizations tr, String method) => switch (method) {
    'card' => tr.homePayCard,
    'bank_transfer' => tr.homePayBankTransfer,
    'mobile_wallet' => tr.homePayWallet,
    'loyalty_points' => tr.homePayLoyalty,
    'credit' => tr.homePayCredit,
    'split' => tr.homePaySplit,
    _ => tr.homePayOther,
  };

  /// Largest-remainder rounding so the shown percentages sum to 100.
  List<int> _percents(List<double> amounts) {
    final total = amounts.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return List.filled(amounts.length, 0);

    final raw = [for (final a in amounts) a / total * 100];
    final floors = [for (final r in raw) r.floor()];
    var left = 100 - floors.fold<int>(0, (a, b) => a + b);
    final order = List.generate(raw.length, (i) => i)
      ..sort((a, b) => (raw[b] - floors[b]).compareTo(raw[a] - floors[a]));
    for (final i in order) {
      if (left <= 0) break;
      floors[i]++;
      left--;
    }
    return floors;
  }
}

class _Pay {
  final String label;
  final double amount;
  final Color color;

  const _Pay(this.label, this.amount, this.color);
}

class _PayRow extends StatelessWidget {
  final Color color;
  final String label;
  final double amount;
  final int percent;

  const _PayRow({
    required this.color,
    required this.label,
    required this.amount,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: ds.space.sm),
      child: Row(
        spacing: ds.space.sm,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: SizedBox.square(dimension: ds.space.sm),
          ),
          Expanded(child: DsText.body(label)),
          DsAmount(value: homeMoney(amount), size: DsAmountSize.headline),
          SizedBox(
            width: ds.space(48),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: DsText.footnote(
                  '$percent%',
                  color: ds.color.globalForegroundTertiary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
