import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/pos/presentation/pos_screen.dart';
import 'package:amana_pos/utilities/format.dart';
import 'package:flutter/widgets.dart';

/// Floating charge dock: capsule with item count, running total and
/// the button that opens the ticket.
class CartPeek extends StatelessWidget {
  const CartPeek({super.key, required this.state, required this.onTap});

  final PosState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final isLoading = state.submitStatus == PosSubmitStatus.loading;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.sm,
        0,
        ds.space.sm,
        ds.space.xs,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ds.color.globalBackgroundElevated,
          borderRadius: BorderRadius.circular(ds.radius.xl),
          border: Border.all(color: ds.color.globalBackgroundMuted),
          boxShadow: DsEffects.shadowDefault(ds.color.shadowDefault),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.all(ds.space.xs),
          child: Row(
            spacing: ds.space.xs,
            children: [
              Expanded(
                child: DsPressable(
                  onPressed: isLoading ? null : onTap,
                  child: Padding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: ds.space.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DsText.footnote(
                          context.tr.itemCount(state.itemCount),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          color: ds.color.globalForegroundTertiary,
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: DsAmount(
                            value: money(state.total),
                            unit: AppFormat.currency,
                            size: DsAmountSize.title3,
                            align: DsAmountAlign.start,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              DsButton.primary(
                label: context.tr.posCharge,
                isLoading: isLoading,
                onPressed: isLoading ? null : onTap,
                icon: PhosphorIconsRegular.caretRight,
                iconPosition: DsIconPosition.trailing,
                size: DsButtonSize.md,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
