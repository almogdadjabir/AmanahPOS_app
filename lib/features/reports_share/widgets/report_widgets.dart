import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';

/// The Nile Ledger card every report section sits in.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDims.s4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }
}

class ReportCardTitle extends StatelessWidget {
  const ReportCardTitle(this.title, {super.key, this.sub});

  final String title;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDims.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: text.titleSmall!.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          if (sub != null)
            Text(
              sub!,
              style: text.bodySmall!.copyWith(color: colors.textSecondary),
            ),
        ],
      ),
    );
  }
}

/// A thin colour dot and a label (chart legends).
class ReportLegendItem extends StatelessWidget {
  const ReportLegendItem({super.key, required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// "▲ 14%" in green, "▼ 6%" in red, neutral when [up] is null.
class DeltaPill extends StatelessWidget {
  const DeltaPill({super.key, required this.text, required this.up});

  final String text;
  final bool? up;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (bg, fg) = switch (up) {
      true => (colors.successContainer, colors.success),
      false => (colors.dangerContainer, colors.danger),
      null => (colors.chartTrack, colors.textSecondary),
    };
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 3, 10, 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (up != null)
            Icon(
              up! ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded,
              size: 20,
              color: fg,
            ),
          if (up == null) const SizedBox(width: 4),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One line of "What stood out": a tinted icon and a sentence whose first
/// words are bold.
class InsightLine {
  const InsightLine({
    required this.icon,
    required this.bold,
    required this.text,
    this.warn = false,
  });

  final IconData icon;
  final String bold;
  final String text;
  final bool warn;
}

class InsightList extends StatelessWidget {
  const InsightList({super.key, required this.lines});

  final List<InsightLine> lines;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == lines.length - 1 ? 0 : 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: lines[i].warn
                        ? colors.warningContainer
                        : colors.primaryContainer,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    lines[i].icon,
                    size: 18,
                    color: lines[i].warn ? colors.warning : colors.primary,
                  ),
                ),
                const SizedBox(width: AppDims.s3),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: lines[i].bold,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(text: lines[i].text),
                      ],
                    ),
                    style: text.bodyMedium!.copyWith(color: colors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One segment of a [StackedBar].
class StackSegment {
  const StackSegment({
    required this.label,
    required this.valueText,
    required this.percentText,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String valueText;
  final String percentText;
  final double fraction;
  final Color color;
}

/// ONE bar split by share, with a legend of name, percent and value under it.
/// The bar reads in the text direction (starts on the right in Arabic).
class StackedBar extends StatelessWidget {
  const StackedBar({super.key, required this.segments});

  final List<StackSegment> segments;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final live = segments.where((s) => s.fraction > 0).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: SizedBox(
            height: 14,
            child: Row(
              children: [
                for (var i = 0; i < live.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Expanded(
                    flex: (live[i].fraction * 1000).round().clamp(1, 1000),
                    child: ColoredBox(color: live[i].color),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDims.s3),
        for (final s in segments)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: s.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium!.copyWith(color: colors.textPrimary),
                  ),
                ),
                const SizedBox(width: 8),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    s.percentText,
                    style: text.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 72,
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      s.valueText,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall!.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A name, a number and a thin bar under them.
class HBarRow extends StatelessWidget {
  const HBarRow({
    super.key,
    required this.label,
    required this.valueText,
    required this.fraction,
    this.sub,
    this.trailingNote,
    this.onTap,
  });

  final String label;
  final String valueText;
  final double fraction;
  final String? sub;
  final String? trailingNote;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium!.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(width: AppDims.s2),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  valueText,
                  style: text.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (sub != null)
            Text(sub!, style: text.bodySmall!.copyWith(color: colors.textHint)),
          const SizedBox(height: 4),
          Container(
            height: 8,
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: colors.chartTrack,
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              widthFactor: f,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Share icon at the end of a report's nav bar (same look as the one on
/// the sale detail). Greyed out while [onTap] is null.
class ReportShareButton extends StatelessWidget {
  const ReportShareButton({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: Icon(
            PhosphorIconsRegular.export,
            size: 24,
            color: onTap == null ? colors.disabled : colors.primary,
          ),
        ),
      ),
    );
  }
}
