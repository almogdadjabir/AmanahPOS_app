import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:flutter/widgets.dart';

/// A white-card row with a title, a grey detail line and a switch.
class FxSwitchRow extends StatelessWidget {
  const FxSwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => KitRow(
    title: title,
    subtitle: subtitle,
    trailing: DsSwitch(
      value: value,
      onChanged: onChanged,
      semanticLabel: title,
    ),
  );
}

/// Label (110 wide, wraps to two lines), field, optional unit at the end.
class FxFieldRow extends StatelessWidget {
  const FxFieldRow({
    super.key,
    required this.label,
    required this.child,
    this.unit,
    this.muted = false,
    this.flat = false,
  });

  final String label;
  final Widget child;
  final String? unit;
  final bool muted;

  /// No fill: the row sits on a [FxLockedCard].
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      color: flat ? null : ds.color.globalBackgroundElevated,
      constraints: BoxConstraints(minHeight: ds.space(50)),
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(16),
        vertical: ds.space(10),
      ),
      child: Row(
        spacing: ds.space(12),
        children: [
          SizedBox(
            width: ds.space(110),
            child: KitText(
              label,
              size: 16,
              maxLines: 2,
              color: muted ? ds.color.globalForegroundSecondary : null,
            ),
          ),
          Expanded(child: child),
          if (unit != null)
            KitText(unit!, size: 15, color: ds.color.globalForegroundSecondary),
        ],
      ),
    );
  }
}

/// A read-only value with a lock at the end (the calculated price).
class FxLockedValue extends StatelessWidget {
  const FxLockedValue({super.key, required this.text, this.bold = false});

  final String text;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      children: [
        Expanded(
          child: KitText(
            text,
            size: 16,
            weight: bold ? 600 : 400,
            color: text == '—' ? ds.color.globalForegroundTertiary : null,
          ),
        ),
        DsIcon(
          PhosphorIconsRegular.lock,
          size: ds.space(16),
          color: ds.color.globalForegroundTertiary,
        ),
      ],
    );
  }
}

/// The blue information card.
class FxInfoCard extends StatelessWidget {
  const FxInfoCard(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final ink = ds.color.systemInfoForegroundPrimary;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space(16),
        vertical: ds.space(14),
      ),
      decoration: ShapeDecoration(
        color: ds.color.systemInfoBackgroundSecondary,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(ds.radius.xl),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space(8),
        children: [
          DsIcon(PhosphorIconsBold.info, size: ds.space(22), color: ink),
          Expanded(child: KitText(text, size: 15, color: ink)),
        ],
      ),
    );
  }
}

/// The calculated prices: a card in the page's own colour (the mockup's
/// greyed `ro` card), so it reads as not editable.
class FxLockedCard extends StatelessWidget {
  const FxLockedCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: ds.color.globalBackgroundBase,
        shadows: DsEffects.shadowDefault(ds.color.shadowDefault),
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(ds.radius.xl),
        ),
      ),
      child: DsClip(
        borderRadius: BorderRadius.circular(ds.radius.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: ds.space(16)),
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
