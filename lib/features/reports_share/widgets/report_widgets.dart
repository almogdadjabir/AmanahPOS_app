import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// The card every report section sits in.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(ds.space.md),
      decoration: ShapeDecoration(
        color: ds.color.globalBackgroundElevated,
        shadows: DsEffects.shadowDefault(ds.color.shadowDefault),
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(ds.radius.lg),
        ),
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
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DsText.headline(title),
          if (sub != null)
            DsText.footnote(sub!, color: ds.color.globalForegroundSecondary),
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
    final ds = context.ds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: ds.space.xs2,
      children: [
        Container(
          width: ds.space.xs,
          height: ds.space.xs,
          decoration: ShapeDecoration(
            color: color,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.radius.xs / 2),
            ),
          ),
        ),
        Flexible(
          child: DsText.footnote(
            label,
            color: ds.color.globalForegroundSecondary,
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
    final ds = context.ds;
    final c = ds.color;
    final (bg, fg) = switch (up) {
      true => (
        c.systemPositiveBackgroundSecondary,
        c.systemPositiveForegroundPrimary,
      ),
      false => (
        c.systemNegativeBackgroundSecondary,
        c.systemNegativeForegroundPrimary,
      ),
      null => (c.globalBackgroundMuted, c.globalForegroundSecondary),
    };
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.xs,
        ds.space.xs2 / 2,
        ds.space.sm,
        ds.space.xs2 / 2,
      ),
      decoration: ShapeDecoration(color: bg, shape: StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ds.space.xs2,
        children: [
          if (up != null)
            DsIcon(
              up! ? PhosphorIconsFill.caretUp : PhosphorIconsFill.caretDown,
              size: 14,
              color: fg,
            ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: DsText.footnote(text, color: fg),
          ),
        ],
      ),
    );
  }
}

/// One line of "What stood out": a tinted icon and a sentence whose first
/// words lead.
class InsightLine {
  const InsightLine({
    required this.icon,
    required this.bold,
    required this.text,
    this.warn = false,
    this.mirrorIcon = false,
  });

  final IconData icon;

  /// Direction-bearing glyph (undo arrow): flipped in RTL.
  final bool mirrorIcon;
  final String bold;
  final String text;
  final bool warn;
}

class InsightList extends StatelessWidget {
  const InsightList({super.key, required this.lines});

  final List<InsightLine> lines;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    return Column(
      spacing: ds.space.sm,
      children: [
        for (final line in lines)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ds.space.sm,
            children: [
              Container(
                width: ds.space(32),
                height: ds.space(32),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: line.warn
                      ? c.systemWarningBackgroundSecondary
                      : ds.brand.brandBackgroundSecondary,
                  shape: DsShape.adaptive(
                    borderRadius: BorderRadius.circular(ds.radius.sm),
                  ),
                ),
                child: DsIcon(
                  line.icon,
                  mirrorInRtl: line.mirrorIcon,
                  size: 18,
                  color: line.warn
                      ? c.systemWarningForegroundPrimary
                      : ds.brand.brandForegroundPrimary,
                ),
              ),
              Expanded(child: DsText.callout('${line.bold}${line.text}')),
            ],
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
    this.onTap,
  });

  final String label;
  final String valueText;
  final String percentText;
  final double fraction;
  final Color color;
  final VoidCallback? onTap;
}

/// ONE bar split by share, with a legend of name, percent and value under it.
/// The bar reads in the text direction (starts on the right in Arabic).
class StackedBar extends StatelessWidget {
  const StackedBar({super.key, required this.segments});

  final List<StackSegment> segments;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final live = segments.where((s) => s.fraction > 0).toList();
    // From 130% text the name, share and amount no longer fit on one line.
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ds.space.xs,
      children: [
        DsClip(
          borderRadius: BorderRadius.circular(ds.radius.xs),
          child: SizedBox(
            height: ds.space(14),
            child: Row(
              // Without this the childless segments are 0 high.
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.xs2 / 2,
              children: [
                for (final s in live)
                  Expanded(
                    flex: (s.fraction * 1000).round().clamp(1, 1000),
                    child: ColoredBox(color: s.color),
                  ),
              ],
            ),
          ),
        ),
        for (final s in segments)
          _tappable(
            s.onTap,
            large
                ? _LargeLegendRow(segment: s)
                : Row(
                    spacing: ds.space.xs,
                    children: [
                      Container(
                        width: ds.space(10),
                        height: ds.space(10),
                        decoration: ShapeDecoration(
                          color: s.color,
                          shape: DsShape.adaptive(
                            borderRadius: BorderRadius.circular(
                              ds.radius.xs / 2,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: DsText.callout(
                          s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: DsText.callout(s.percentText),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(minWidth: ds.space(72)),
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: DsText.footnote(
                            s.valueText,
                            align: TextAlign.end,
                            color: ds.color.globalForegroundSecondary,
                          ),
                        ),
                      ),
                      if (s.onTap != null)
                        DsIcon(
                          PhosphorIconsRegular.caretRight,
                          size: 14,
                          color: ds.color.globalForegroundDisabled,
                          mirrorInRtl: true,
                        ),
                    ],
                  ),
          ),
      ],
    );
  }

  Widget _tappable(VoidCallback? onTap, Widget row) => onTap == null
      ? row
      : DsPressable(
          onPressed: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DsSpace.xs2),
            child: row,
          ),
        );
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
    final ds = context.ds;
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    // The chevron that says "this row opens something".
    final caret = DsIcon(
      PhosphorIconsRegular.caretRight,
      size: 14,
      color: ds.color.globalForegroundDisabled,
      mirrorInRtl: true,
    );
    final row = Padding(
      padding: EdgeInsets.only(top: ds.space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space.xs2,
        children: [
          if (MediaQuery.textScalerOf(context).scale(10) > 13) ...[
            // Large text: the name over the whole amount, nothing cut.
            Row(
              spacing: ds.space.xs,
              children: [
                Expanded(
                  child: DsText.callout(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onTap != null) caret,
              ],
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: DsText.callout(valueText),
            ),
          ] else
            Row(
              spacing: ds.space.xs,
              children: [
                Expanded(
                  child: DsText.callout(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: DsText.callout(valueText),
                ),
                if (onTap != null) caret,
              ],
            ),
          if (sub != null)
            DsText.footnote(sub!, color: ds.color.globalForegroundTertiary),
          Container(
            height: ds.space.xs,
            alignment: AlignmentDirectional.centerStart,
            decoration: ShapeDecoration(
              color: ds.color.globalBackgroundMuted,
              shape: DsShape.adaptive(
                borderRadius: BorderRadius.circular(ds.radius.xs),
              ),
            ),
            child: FractionallySizedBox(
              widthFactor: f,
              // Without this the childless fill is 0 high.
              heightFactor: 1,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: ds.brand.brandBackgroundPrimary,
                  shape: DsShape.adaptive(
                    borderRadius: BorderRadius.circular(ds.radius.xs),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return onTap == null ? row : DsPressable(onPressed: onTap, child: row);
  }
}

/// The Share icon at the end of a report's nav bar. Greyed out while [onTap]
/// is null.
class ReportShareButton extends StatelessWidget {
  const ReportShareButton({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsPressable(
      onPressed: onTap,
      child: DsIcon(
        PhosphorIconsRegular.export,
        size: 24,
        color: onTap == null
            ? ds.color.globalForegroundDisabled
            : ds.brand.brandForegroundPrimary,
      ),
    );
  }
}

/// A legend row for large text: name and share on top, the whole amount under
/// it (never cut), so nothing overflows on a narrow phone.
class _LargeLegendRow extends StatelessWidget {
  const _LargeLegendRow({required this.segment});

  final StackSegment segment;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final s = segment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: ds.space.xs,
          children: [
            Container(
              width: ds.space(10),
              height: ds.space(10),
              decoration: ShapeDecoration(
                color: s.color,
                shape: DsShape.adaptive(
                  borderRadius: BorderRadius.circular(ds.radius.xs / 2),
                ),
              ),
            ),
            Expanded(child: DsText.callout(s.label, maxLines: 2)),
            Directionality(
              textDirection: TextDirection.ltr,
              child: DsText.callout(s.percentText),
            ),
            if (s.onTap != null)
              DsIcon(
                PhosphorIconsRegular.caretRight,
                size: 14,
                color: ds.color.globalForegroundDisabled,
                mirrorInRtl: true,
              ),
          ],
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: ds.space(10) + ds.space.xs,
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: DsText.footnote(
              s.valueText,
              color: ds.color.globalForegroundSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
