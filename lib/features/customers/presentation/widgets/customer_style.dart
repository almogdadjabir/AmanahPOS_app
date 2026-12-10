import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// The customer screens' look, as approved in the sample: 16pt regular row
/// titles, 13pt grey details, 20pt cards. Sizes are the sample's own.

class CustomerText extends StatelessWidget {
  const CustomerText(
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
class CustomerAmount extends StatelessWidget {
  const CustomerAmount({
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
      style: CustomerText.style(
        context,
        size: size,
        weight: weight,
        color: color,
      ),
      children: [
        TextSpan(text: value),
        TextSpan(
          text: ' $unit',
          style: CustomerText.style(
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

BoxDecoration customerCardDecoration(
  BuildContext context, {
  double radius = 20,
}) {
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
class CustomerCard extends StatelessWidget {
  const CustomerCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DecoratedBox(
      decoration: customerCardDecoration(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ds.space(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: ds.space.md),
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
class CustomerRowTile extends StatelessWidget {
  const CustomerRowTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.pill,
    this.trailing,
    this.onTap,
    this.muted = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? pill;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// A deactivated customer's name.
  final bool muted;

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
                      child: CustomerText(
                        title,
                        size: 16,
                        maxLines: 1,
                        color: muted
                            ? ds.color.globalForegroundSecondary
                            : null,
                      ),
                    ),
                    ?pill,
                  ],
                ),
                if (detail != null)
                  CustomerText(
                    detail,
                    size: 13,
                    maxLines: 2,
                    color: ds.color.globalForegroundSecondary,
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

class CustomerCaret extends StatelessWidget {
  const CustomerCaret({super.key});

  @override
  Widget build(BuildContext context) => DsIcon(
    PhosphorIconsBold.caretRight,
    size: context.ds.space(15),
    mirrorInRtl: true,
    color: context.ds.color.globalForegroundTertiary,
  );
}

/// The small tag beside a name: Not synced, Sync failed, Inactive.
class CustomerPill extends StatelessWidget {
  const CustomerPill(this.label, {super.key, this.negative = false});

  final String label;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(8),
        vertical: ds.space(2),
      ),
      decoration: BoxDecoration(
        color: negative
            ? ds.color.systemNegativeBackgroundSecondary
            : ds.color.globalBackgroundMuted,
        borderRadius: BorderRadius.circular(ds.radius.full),
      ),
      child: CustomerText(
        label,
        size: 11,
        color: negative ? ds.color.systemNegativeBackgroundPrimary : null,
      ),
    );
  }
}

/// 13 grey over a card, with an optional brand action ("See all").
class CustomerSectionHeader extends StatelessWidget {
  const CustomerSectionHeader(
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
            child: CustomerText(
              title,
              size: 13,
              color: ds.color.globalForegroundSecondary,
            ),
          ),
          if (action != null)
            DsPressable(
              onPressed: onAction,
              child: CustomerText(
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
class CustomerActionTile extends StatelessWidget {
  const CustomerActionTile({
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
          decoration: customerCardDecoration(context, radius: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space(4),
            children: [
              DsIcon(icon, size: ds.space(22), color: color),
              CustomerText(
                label,
                size: 14,
                weight: 500,
                color: color,
                maxLines: 1,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A brand text action with an icon, centred.
class CustomerLink extends StatelessWidget {
  const CustomerLink({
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
              child: CustomerText(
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
class CustomerButton extends StatelessWidget {
  const CustomerButton({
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
                child: CustomerText(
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
class CustomerAlert extends StatelessWidget {
  const CustomerAlert({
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
            Expanded(child: CustomerText(message, size: 15, color: on)),
            DsPressable(
              onPressed: onAction,
              child: Text(
                actionLabel,
                style:
                    CustomerText.style(
                      context,
                      size: 15,
                      weight: 700,
                      color: on,
                    ).copyWith(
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
