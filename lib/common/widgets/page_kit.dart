import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// The look of the approved samples (customers, categories, team, tills):
/// 16pt regular row titles, 13pt grey details, 20pt cards on one soft shadow.
/// Sizes are the sample's own.

class KitText extends StatelessWidget {
  const KitText(
    this.data, {
    super.key,
    required this.size,
    this.weight = 400,
    this.color,
    this.align,
    this.maxLines,
  });

  final String data;
  final double size;
  final int weight;
  final Color? color;
  final TextAlign? align;
  final int? maxLines;

  static TextStyle style(
    BuildContext context, {
    required double size,
    int weight = 400,
    Color? color,
  }) {
    final ds = context.ds;
    final base = ds.text.body;
    return base.copyWith(
      // 17 is the body size, so the sample's sizes scale with the rest.
      fontSize: base.fontSize! * size / 17,
      fontWeight: FontWeight.values[weight ~/ 100 - 1],
      letterSpacing: 0,
      height: 1.35,
      color: color ?? ds.color.globalForegroundPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  @override
  Widget build(BuildContext context) => Text(
    data,
    textAlign: align,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: style(context, size: size, weight: weight, color: color),
  );
}

/// "12,500 SDG" with a large number and a small unit.
class KitAmount extends StatelessWidget {
  const KitAmount({
    super.key,
    required this.value,
    required this.unit,
    required this.size,
    required this.unitSize,
    this.weight = 700,
    this.color,
    this.unitColor,
  });

  final String value;
  final String unit;
  final double size;
  final double unitSize;
  final int weight;
  final Color? color;

  /// Defaults to [color], or grey when that is null too.
  final Color? unitColor;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: KitText.style(context, size: size, weight: weight, color: color),
      children: [
        TextSpan(text: dsFigure(context, value)),
        TextSpan(
          text: ' $unit',
          style: KitText.style(
            context,
            size: unitSize,
            weight: weight,
            color:
                unitColor ??
                color ??
                context.ds.color.globalForegroundSecondary,
          ),
        ),
      ],
    ),
  );
}

BoxDecoration kitCardDecoration(BuildContext context, {double radius = 20}) {
  final ds = context.ds;
  return BoxDecoration(
    color: ds.color.globalBackgroundElevated,
    borderRadius: BorderRadius.circular(ds.space(radius)),
    // Soft and low: no hard edge under the card.
    boxShadow: const [
      BoxShadow(color: Color(0x0A000000), offset: Offset(0, 4), blurRadius: 16),
    ],
  );
}

/// A white card of rows with hairlines between them.
class KitCard extends StatelessWidget {
  const KitCard({super.key, required this.children, this.dividerStart = 16});

  final List<Widget> children;

  /// Where the hairlines start, to line up with the rows' text.
  final double dividerStart;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DecoratedBox(
      decoration: kitCardDecoration(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ds.space(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: ds.space(dividerStart),
                  ),
                  child: const DsDivider(),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Title 16, detail 13 grey, with an optional avatar, pill and trailing part.
class KitRow extends StatelessWidget {
  const KitRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.pill,
    this.trailing,
    this.onTap,
    this.muted = false,
    this.titleColor,
    this.titleWeight = 400,
    this.subtitleLeading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? pill;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// A deactivated customer's name.
  final bool muted;

  final Color? titleColor;
  final int titleWeight;

  /// Sits before [subtitle], e.g. a status dot.
  final Widget? subtitleLeading;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final detail = subtitle;

    final row = Container(
      color: ds.color.globalBackgroundElevated,
      constraints: BoxConstraints(minHeight: ds.space(50)),
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(16),
        vertical: ds.space(10),
      ),
      child: Row(
        spacing: ds.space(12),
        children: [
          ?leading,
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: ds.space(6),
                  children: [
                    Flexible(
                      child: KitText(
                        title,
                        size: 16,
                        weight: titleWeight,
                        maxLines: 1,
                        color: muted
                            ? ds.color.globalForegroundSecondary
                            : titleColor,
                      ),
                    ),
                    ?pill,
                  ],
                ),
                if (detail != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ?subtitleLeading,
                      Flexible(
                        child: KitText(
                          detail,
                          size: 13,
                          maxLines: 2,
                          color: ds.color.globalForegroundSecondary,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );

    return onTap == null ? row : DsPressable(onPressed: onTap, child: row);
  }
}

class KitCaret extends StatelessWidget {
  const KitCaret({super.key});

  @override
  Widget build(BuildContext context) => DsIcon(
    PhosphorIconsBold.caretRight,
    size: context.ds.space(15),
    mirrorInRtl: true,
    color: context.ds.color.globalForegroundTertiary,
  );
}

enum KitPillTone { muted, negative, positive, warning }

/// The small tag beside a name: Not synced, Sync failed, Invited, Shift open.
class KitPill extends StatelessWidget {
  const KitPill(
    this.label, {
    super.key,
    this.negative = false,
    this.tone = KitPillTone.muted,
  });

  final String label;
  final bool negative;
  final KitPillTone tone;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final (Color fill, Color? ink) = switch (negative
        ? KitPillTone.negative
        : tone) {
      KitPillTone.muted => (ds.color.globalBackgroundMuted, null),
      KitPillTone.negative => (
        ds.color.systemNegativeBackgroundSecondary,
        ds.color.systemNegativeBackgroundPrimary,
      ),
      KitPillTone.positive => (
        ds.color.systemPositiveBackgroundSecondary,
        ds.color.systemPositiveForegroundSecondary,
      ),
      KitPillTone.warning => (
        ds.color.systemWarningBackgroundSecondary,
        ds.color.systemWarningForegroundSecondary,
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(8),
        vertical: ds.space(2),
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(ds.radius.full),
      ),
      child: KitText(label, size: 11, color: ink),
    );
  }
}

/// 13 grey over a card, with an optional brand action ("See all").
class KitSectionHeader extends StatelessWidget {
  const KitSectionHeader(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final action = actionLabel;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        ds.space(16),
        ds.space(10),
        ds.space(16),
        ds.space(6),
      ),
      child: Row(
        children: [
          Expanded(
            child: KitText(
              title,
              size: 13,
              color: ds.color.globalForegroundSecondary,
            ),
          ),
          if (action != null)
            DsPressable(
              onPressed: onAction,
              child: KitText(
                action,
                size: 13,
                weight: 600,
                color: ds.brand.brandForegroundPrimary,
              ),
            ),
        ],
      ),
    );
  }
}

/// Call / WhatsApp: white tile, brand icon and label.
class KitActionTile extends StatelessWidget {
  const KitActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = onPressed == null
        ? ds.color.globalForegroundTertiary
        : ds.brand.brandForegroundPrimary;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: DsPressable(
        onPressed: onPressed,
        child: Container(
          padding: EdgeInsets.all(ds.space(12)),
          decoration: kitCardDecoration(context, radius: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space(4),
            children: [
              DsIcon(icon, size: ds.space(22), color: color),
              KitText(label, size: 14, weight: 500, color: color, maxLines: 1),
            ],
          ),
        ),
      ),
    );
  }
}

/// A brand text action with an icon, centred.
class KitLink extends StatelessWidget {
  const KitLink({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = ds.brand.brandForegroundPrimary;

    return DsPressable(
      onPressed: onPressed,
      child: Padding(
        padding: EdgeInsets.only(top: ds.space(10), bottom: ds.space(2)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: ds.space(6),
          children: [
            DsIcon(icon, size: ds.space(16), color: color),
            Flexible(
              child: KitText(
                label,
                size: 15,
                weight: 600,
                color: color,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill button with a 16pt semibold label: brand, or quiet grey.
class KitButton extends StatelessWidget {
  const KitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.quiet = false,
    this.large = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool quiet;

  /// The dock's button.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = quiet
        ? ds.color.globalForegroundPrimary
        : ds.color.globalForegroundOnAccent;
    final glyph = icon;

    return Semantics(
      button: true,
      child: DsPressable(
        onPressed: onPressed,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: ds.space(12),
            vertical: ds.space(large ? 16 : 12),
          ),
          decoration: BoxDecoration(
            color: quiet
                ? ds.color.globalBackgroundBase
                : ds.brand.brandBackgroundPrimary,
            borderRadius: BorderRadius.circular(ds.radius.full),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: ds.space(8),
            children: [
              if (glyph != null)
                DsIcon(glyph, size: ds.space(16), color: color),
              Flexible(
                child: KitText(
                  label,
                  size: 16,
                  weight: 600,
                  color: color,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A solid red or orange notice with an underlined action.
class KitAlert extends StatelessWidget {
  const KitAlert({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.warning = false,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  /// Orange instead of red.
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final on = ds.color.globalForegroundOnAccent;

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: ds.space(16),
          vertical: ds.space(14),
        ),
        decoration: BoxDecoration(
          color: warning
              ? ds.color.systemWarningBackgroundPrimary
              : ds.color.systemNegativeBackgroundPrimary,
          borderRadius: BorderRadius.circular(ds.space(20)),
        ),
        child: Row(
          spacing: ds.space(12),
          children: [
            DsIcon(PhosphorIconsRegular.warning, size: ds.space(20), color: on),
            Expanded(child: KitText(message, size: 15, color: on)),
            DsPressable(
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: KitText.style(context, size: 15, weight: 700, color: on)
                    .copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: on,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 44pt rounded icon tile at the start of a row. [off] greys it.
class KitIconTile extends StatelessWidget {
  const KitIconTile(
    this.icon, {
    super.key,
    this.off = false,
    this.size = 44,
    this.radius = 12,
    this.iconSize = 22,
  });

  final IconData icon;
  final bool off;
  final double size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      width: ds.space(size),
      height: ds.space(size),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: off
            ? ds.color.globalBackgroundMuted
            : ds.brand.brandBackgroundSecondary,
        borderRadius: BorderRadius.circular(ds.space(radius)),
      ),
      child: DsIcon(
        icon,
        size: ds.space(iconSize),
        color: off
            ? ds.color.globalForegroundSecondary
            : ds.brand.brandForegroundPrimary,
      ),
    );
  }
}

/// A one-action card: centred red text (delete, remove, deactivate), or brand
/// text with [negative] false.
class KitActionCard extends StatelessWidget {
  const KitActionCard({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.negative = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = negative
        ? ds.color.systemNegativeBackgroundPrimary
        : ds.brand.brandForegroundPrimary;
    final glyph = icon;

    return KitCard(
      children: [
        Semantics(
          button: true,
          child: DsPressable(
            onPressed: onPressed,
            child: Padding(
              padding: EdgeInsets.all(ds.space(14)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: ds.space(8),
                children: [
                  if (glyph != null)
                    DsIcon(glyph, size: ds.space(16), color: color),
                  Flexible(
                    child: KitText(
                      label,
                      size: 16,
                      weight: 500,
                      color: color,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Label at the start (80pt), value or field after it.
class KitFormRow extends StatelessWidget {
  const KitFormRow({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: ds.space(50)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: ds.space(16),
          vertical: ds.space(10),
        ),
        child: Row(
          spacing: ds.space(12),
          children: [
            SizedBox(
              width: ds.space(80),
              child: KitText(label, size: 16, maxLines: 2),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
    return onTap == null ? row : DsPressable(onPressed: onTap, child: row);
  }
}

/// "Role ........ Cashier >": title at the start, grey value at the end.
class KitValueRow extends StatelessWidget {
  const KitValueRow({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => KitRow(
    title: label,
    onTap: onTap,
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: context.ds.space(12),
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: context.ds.space(180)),
          child: KitText(
            value,
            size: 16,
            maxLines: 1,
            color: context.ds.color.globalForegroundSecondary,
          ),
        ),
        if (onTap != null) const KitCaret(),
      ],
    ),
  );
}

/// A footnote under a card.
class KitFooter extends StatelessWidget {
  const KitFooter(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.fromLTRB(ds.space(16), 0, ds.space(16), 0),
      child: KitText(text, size: 13, color: ds.color.globalForegroundSecondary),
    );
  }
}

/// A sheet floating 8pt off the edges on the grouped background: 34pt
/// corners, centred 20pt title, then [child].
class KitSheetFrame extends StatelessWidget {
  const KitSheetFrame({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Align(
      alignment: Alignment.bottomCenter,
      // Shrink to the card: a full-height root swallows taps above it.
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          ds.space(8),
          0,
          ds.space(8),
          ds.space(8) + keyboard,
        ),
        child: Semantics(
          container: true,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              ds.space(16),
              ds.space(16),
              ds.space(16),
              safe > ds.space(22) ? safe : ds.space(22),
            ),
            decoration: BoxDecoration(
              color: ds.color.globalBackgroundBase,
              borderRadius: BorderRadius.circular(ds.space(34)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: KitText(
                    title,
                    size: 20,
                    weight: 600,
                    align: TextAlign.center,
                    maxLines: 2,
                  ),
                ),
                SizedBox(height: ds.space(12)),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// [KitSheetFrame] with an optional grey line, then [children] 8pt apart.
Future<T?> showKitSheet<T>(
  BuildContext context, {
  required String title,
  String? message,
  required List<Widget> Function(BuildContext sheetContext) children,
}) => showDsSheet<T>(
  context,
  builder: (sheetContext) {
    final ds = sheetContext.ds;
    return KitSheetFrame(
      title: title,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ds.space(8),
          children: [
            if (message != null)
              KitText(
                message,
                size: 15,
                align: TextAlign.center,
                color: ds.color.globalForegroundSecondary,
              ),
            ...children(sheetContext),
          ],
        ),
      ),
    );
  },
);

/// A sheet button: brand, red, or white (quiet, optionally with red text).
class KitSheetButton extends StatelessWidget {
  const KitSheetButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.white = false,
    this.negative = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool white;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final fill = white
        ? ds.color.globalBackgroundElevated
        : negative
        ? ds.color.systemNegativeBackgroundPrimary
        : ds.brand.brandBackgroundPrimary;
    final ink = white
        ? (negative
              ? ds.color.systemNegativeBackgroundPrimary
              : ds.color.globalForegroundPrimary)
        : ds.color.globalForegroundOnAccent;
    final glyph = icon;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: DsPressable(
        onPressed: onPressed,
        child: Opacity(
          opacity: onPressed == null ? DsOpacity.o50 : 1,
          child: Container(
            padding: EdgeInsets.all(ds.space(14)),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(ds.radius.full),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: ds.space(8),
              children: [
                if (glyph != null)
                  DsIcon(glyph, size: ds.space(16), color: ink),
                Flexible(
                  child: KitText(
                    label,
                    size: 16,
                    weight: 600,
                    color: ink,
                    maxLines: 2,
                    align: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Nothing here yet: a brand icon, a bold line and a grey line in a card.
class KitEmptyCard extends StatelessWidget {
  const KitEmptyCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DecoratedBox(
      decoration: kitCardDecoration(context),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: ds.space(20),
          vertical: ds.space(28),
        ),
        child: Column(
          children: [
            DsIcon(
              icon,
              size: ds.space(40),
              color: ds.brand.brandForegroundPrimary,
            ),
            SizedBox(height: ds.space(8)),
            KitText(title, size: 16, weight: 700, align: TextAlign.center),
            SizedBox(height: ds.space(4)),
            KitText(
              body,
              size: 16,
              align: TextAlign.center,
              color: ds.color.globalForegroundSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// The 24pt round check of a multi-select row.
class KitCheck extends StatelessWidget {
  const KitCheck(this.on, {super.key});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      width: ds.space(24),
      height: ds.space(24),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: on ? ds.brand.brandBackgroundPrimary : null,
        shape: BoxShape.circle,
        border: Border.all(
          width: 1.5,
          color: on
              ? ds.brand.brandBackgroundPrimary
              : ds.color.globalForegroundDisabled,
        ),
      ),
      child: on
          ? DsIcon(
              PhosphorIconsBold.check,
              size: ds.space(14),
              color: ds.color.globalForegroundOnAccent,
            )
          : null,
    );
  }
}

/// The dock of a page's one main action.
class KitDock extends StatelessWidget {
  const KitDock({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DsDock(
    child: KitButton(
      large: true,
      icon: icon,
      label: label,
      onPressed: onPressed,
    ),
  );
}

enum KitStepState { pending, active, done }

/// A numbered step: grey, brand when it is the current one, green when done.
class KitStep extends StatelessWidget {
  const KitStep({
    super.key,
    required this.number,
    required this.title,
    this.detail,
    this.state = KitStepState.pending,
  });

  final int number;
  final String title;
  final String? detail;
  final KitStepState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final fill = switch (state) {
      KitStepState.pending => ds.color.globalBackgroundMuted,
      KitStepState.active => ds.brand.brandBackgroundPrimary,
      KitStepState.done => ds.color.systemPositiveBackgroundPrimary,
    };
    final ink = state == KitStepState.pending
        ? ds.color.globalForegroundSecondary
        : ds.color.globalForegroundOnAccent;
    final note = detail;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(16),
        vertical: ds.space(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space(14),
        children: [
          Container(
            width: ds.space(28),
            height: ds.space(28),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
            child: state == KitStepState.done
                ? DsIcon(
                    PhosphorIconsBold.check,
                    size: ds.space(14),
                    color: ink,
                  )
                : KitText('$number', size: 14, weight: 600, color: ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KitText(title, size: 16),
                if (note != null)
                  KitText(
                    note,
                    size: 13,
                    color: ds.color.globalForegroundSecondary,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// White card holding [KitStep]s, no hairlines between them.
class KitSteps extends StatelessWidget {
  const KitSteps({super.key, required this.steps});

  final List<KitStep> steps;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: kitCardDecoration(context),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: steps,
    ),
  );
}
