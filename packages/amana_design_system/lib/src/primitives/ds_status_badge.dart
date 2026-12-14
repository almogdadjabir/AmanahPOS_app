import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_gap.dart';

enum _Status { approved, inProcess, rejected }

class DsStatusBadge extends StatelessWidget {
  const DsStatusBadge._(
    this.label, {
    required _Status status,
    required this.hasIcon,
    this.isSubtle = false,
    super.key,
  }) : _status = status;

  const DsStatusBadge.approved(String label, {bool hasIcon = true, bool isSubtle = false, Key? key})
    : this._(label, status: _Status.approved, hasIcon: hasIcon, isSubtle: isSubtle, key: key);

  const DsStatusBadge.inProcess(
    String label, {
    bool hasIcon = true,
    bool isSubtle = false,
    Key? key,
  }) : this._(label, status: _Status.inProcess, hasIcon: hasIcon, isSubtle: isSubtle, key: key);

  const DsStatusBadge.rejected(String label, {bool hasIcon = true, bool isSubtle = false, Key? key})
    : this._(label, status: _Status.rejected, hasIcon: hasIcon, isSubtle: isSubtle, key: key);

  final String label;
  final bool hasIcon;
  final bool isSubtle;
  final _Status _status;

  static const double _iconSize = 24;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    final b = ds.brand;
    final (Color background, Color foreground) = switch ((_status, isSubtle)) {
      (_Status.approved, false) => (c.systemPositiveBackgroundPrimary, c.globalForegroundOnAccent),
      (_Status.inProcess, false) => (c.systemWarningBackgroundPrimary, c.globalForegroundOnAccent),
      (_Status.rejected, false) => (c.systemNegativeBackgroundPrimary, c.globalForegroundOnAccent),
      (_Status.approved, true) => (b.brandBackgroundSecondary, b.brandForegroundSecondary),
      (_Status.inProcess, true) => (
        c.systemWarningBackgroundSecondary,
        c.systemWarningForegroundSecondary,
      ),
      (_Status.rejected, true) => (
        c.systemNegativeBackgroundSecondary,
        c.systemNegativeForegroundPrimary,
      ),
    };
    final iconSize = isSubtle ? ds.space(16) : _iconSize;

    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Container(
        height: isSubtle ? ds.space(28) : null,
        padding: isSubtle
            ? EdgeInsets.symmetric(horizontal: ds.space.sm)
            : EdgeInsets.symmetric(horizontal: ds.space.xs, vertical: ds.space.xs2),
        decoration: ShapeDecoration(
          color: background,
          shape: DsShape.adaptive(borderRadius: BorderRadius.circular(ds.radius.xl3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasIcon) ...[
              DsPlainIcon(
                switch (_status) {
                  _Status.approved => PhosphorIconsFill.checkCircle,
                  _Status.inProcess => PhosphorIconsFill.clock,
                  _Status.rejected => PhosphorIconsFill.warningCircle,
                },
                size: iconSize,
                color: foreground,
              ),
              DsGap.h(ds.space.xs2),
            ] else if (!isSubtle)
              const SizedBox(height: _iconSize),
            Flexible(
              child: Text(
                label,
                style: ds.text.subheadline.copyWith(
                  color: foreground,
                  fontWeight: isSubtle ? FontWeight.w700 : null,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
