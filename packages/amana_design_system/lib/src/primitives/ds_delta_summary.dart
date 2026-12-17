import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';
import 'ds_surface.dart';
import 'ds_text.dart';

/// How a [DsDeltaRow] value reads.
enum DsDeltaTone { neutral, positive, negative, warning }

/// One line of a [DsDeltaSummary]: a label and a value that is already
/// formatted (the design system never does quantity or money maths).
class DsDeltaRow {
  const DsDeltaRow(
    this.label,
    this.value, {
    this.tone = DsDeltaTone.neutral,
    this.emphasis = false,
  });

  final String label;
  final String value;
  final DsDeltaTone tone;

  /// The result line: larger and bold.
  final bool emphasis;
}

/// A before / change / after block: "Recorded 10, Counted 8, Difference
/// -2, New stock 8". Values are shown left-to-right so signs and decimals
/// read the same in Arabic; each row is announced as "label: value".
class DsDeltaSummary extends StatelessWidget {
  const DsDeltaSummary({required this.rows, this.semanticLabel, super.key});

  final List<DsDeltaRow> rows;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    Color toneColor(DsDeltaTone t) => switch (t) {
      DsDeltaTone.positive => c.systemPositiveForegroundPrimary,
      DsDeltaTone.negative => c.systemNegativeForegroundPrimary,
      DsDeltaTone.warning => c.systemWarningForegroundPrimary,
      DsDeltaTone.neutral => c.globalForegroundPrimary,
    };
    return Semantics(
      container: true,
      label: semanticLabel,
      child: DsSurface(
        level: DsSurfaceLevel.elevated,
        padding: EdgeInsets.symmetric(horizontal: ds.space.md, vertical: ds.space.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final r in rows)
              Semantics(
                container: true,
                label: '${r.label}: ${r.value}',
                excludeSemantics: true,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: ds.space.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: ds.space.sm,
                    children: [
                      Expanded(
                        child: r.emphasis
                            ? DsText.headline(r.label, maxLines: 2)
                            : DsText.subheadline(
                                r.label,
                                maxLines: 2,
                                color: c.globalForegroundSecondary,
                              ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: r.emphasis
                            ? DsText.title3(r.value, color: toneColor(r.tone))
                            : DsText.body(r.value, color: toneColor(r.tone)),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
