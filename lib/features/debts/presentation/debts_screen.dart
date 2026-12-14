import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/config/providers/feature_bloc_providers.dart';
import 'package:amana_pos/features/customers/data/models/responses/customer_response_dto.dart';
import 'package:amana_pos/features/customers/presentation/customer_detail_screen.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

import '../data/debt_reader.dart';
import '../domain/debt.dart';

/// Customers who owe money, biggest first, with the total. Reached from More
/// while On account is switched on.
class DebtsScreen extends StatefulWidget {
  const DebtsScreen({super.key, this.reader});

  final DebtReader? reader;

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  // One subscription for the screen's life: a stream made in build() was
  // replaced (and the query re-run) on every rebuild.
  late final Stream<List<Debtor>> _debtors =
      (widget.reader ?? getIt<DebtReader>()).watchDebtors();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return DsPage.pushed(
      title: tr.dtDebtsTitle,
      child: StreamBuilder<List<Debtor>>(
        stream: _debtors,
        builder: (context, snap) {
          final list = snap.data ?? const <Debtor>[];
          final total = list.fold<BigInt>(BigInt.zero, (a, d) => a + d.balance);
          return ListView(
            padding: EdgeInsetsDirectional.fromSTEB(
              ds.space.md,
              DsPage.contentTop(context) + ds.space.md,
              ds.space.md,
              MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
            ),
            children: [
              if (snap.hasError && !snap.hasData)
                DsErrorView(title: tr.somethingWentWrong)
              else if (!snap.hasData)
                Padding(
                  padding: EdgeInsets.all(ds.space.xl),
                  child: Center(
                    child: SizedBox(
                      width: ds.space(22),
                      height: ds.space(22),
                      child: const DsSpinner(),
                    ),
                  ),
                )
              else if (list.isEmpty)
                DsEmptyView(
                  icon: PhosphorIconsRegular.notebook,
                  title: tr.dtNoDebts,
                )
              else ...[
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: ds.color.globalBackgroundElevated,
                    shadows: DsEffects.shadowDefault(ds.color.shadowDefault),
                    shape: DsShape.adaptive(
                      borderRadius: BorderRadius.circular(ds.radius.xl),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsetsDirectional.all(ds.space.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DsText.subheadline(
                          tr.dtTotalOwed,
                          color: ds.color.globalForegroundSecondary,
                        ),
                        DsAmount(
                          value: shiftMoney(total),
                          size: DsAmountSize.title2,
                          align: DsAmountAlign.start,
                        ),
                        DsText.footnote(
                          tr.dtCustomersCount('${list.length}'),
                          color: ds.color.globalForegroundSecondary,
                        ),
                        DsText.footnote(
                          tr.dtFromPhone,
                          color: ds.color.globalForegroundTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
                DsGap.v(ds.space.md),
                DsList(
                  hasBackground: true,
                  hasDivider: true,
                  children: [
                    for (final d in list)
                      DsListItem(
                        onTap: () => Navigator.of(context).push(
                          motionPageRoute(
                            FeatureBlocProviders.customers(
                              child: CustomerDetailScreen(
                                customer: CustomerData(
                                  id: d.customerId,
                                  name: d.name,
                                ),
                              ),
                            ),
                          ),
                        ),
                        trailing: DsListTrailing(
                          variant: DsListTrailingVariant.text1Line,
                          text: shiftMoney(d.balance),
                        ),
                        child: DsListText.oneLine(
                          d.name.isEmpty ? '—' : d.name,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
