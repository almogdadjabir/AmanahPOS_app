import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:flutter/widgets.dart';

/// Day, week, month or a custom range, and under it the dates on screen with
/// arrows to the period before and after.
class ReportPeriodBar extends StatelessWidget {
  const ReportPeriodBar({
    super.key,
    required this.preset,
    required this.offset,
    required this.dates,
    required this.onPreset,
    required this.onOffset,
    required this.onCustom,
  });

  final ReportPreset preset;
  final int offset;
  final String dates;

  /// A new period length, starting at the running one.
  final ValueChanged<ReportPreset> onPreset;
  final ValueChanged<int> onOffset;
  final VoidCallback onCustom;

  static const List<ReportPreset> _order = [
    ReportPreset.today,
    ReportPreset.thisWeek,
    ReportPreset.thisMonth,
    ReportPreset.custom,
  ];

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final custom = preset == ReportPreset.custom;
    final index = _order.indexOf(preset);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.xs,
      children: [
        DsSegmentedControl(
          segments: [
            DsSegment(tr.rpDay),
            DsSegment(tr.rpWeekShort),
            DsSegment(tr.rpMonthShort),
            DsSegment(tr.rpCustom),
          ],
          selectedIndex: index < 0 ? 0 : index,
          onChanged: (i) => _order[i] == ReportPreset.custom
              ? onCustom()
              : onPreset(_order[i]),
        ),
        Row(
          children: [
            _Arrow(
              icon: PhosphorIconsRegular.caretLeft,
              label: tr.rpEarlier,
              onTap: custom ? null : () => onOffset(offset + 1),
            ),
            Expanded(
              child: DsPressable(
                onPressed: custom ? onCustom : null,
                child: DsText.headline(
                  dates,
                  align: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            _Arrow(
              icon: PhosphorIconsRegular.caretRight,
              label: tr.rpLater,
              onTap: custom || offset == 0 ? null : () => onOffset(offset - 1),
            ),
          ],
        ),
      ],
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: DsPressable(
        onPressed: onTap,
        child: Container(
          width: ds.space(36),
          height: ds.space(36),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: BoxShape.circle,
          ),
          child: DsIcon(
            icon,
            size: 18,
            mirrorInRtl: true,
            color: onTap == null
                ? ds.color.globalForegroundDisabled
                : ds.brand.brandForegroundPrimary,
          ),
        ),
      ),
    );
  }
}
