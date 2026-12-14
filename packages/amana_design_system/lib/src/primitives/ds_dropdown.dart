import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import 'ds_field_frame.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';

class DsDropdown extends StatelessWidget {
  const DsDropdown({
    required this.label,
    required this.onTap,
    this.value,
    this.icon,
    this.selectedIcon,
    this.iconColor,
    this.errorText,
    this.isElevated = true,
    super.key,
  });

  final String label;
  final String? value;
  final IconData? icon;
  final IconData? selectedIcon;
  final Color? iconColor;
  final String? errorText;
  final bool isElevated;
  final VoidCallback? onTap;

  static const double _filledPaddingY = 10;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;
    final hasValue = value != null && value!.isNotEmpty;
    final hasError = errorText != null;
    final leading = hasValue ? (selectedIcon ?? icon) : icon;

    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: label,
      value: value,
      child: DsPressable(
        onPressed: onTap,
        excludeFromSemantics: true,
        child: DsFieldFrame(
          isElevated: isElevated,
          isFocused: false,
          errorText: errorText,
          padding: EdgeInsets.symmetric(
            horizontal: ds.space.xl,
            vertical: hasValue ? ds.space(_filledPaddingY) : ds.space.md,
          ),
          child: ExcludeSemantics(
            child: Row(
              spacing: ds.space.sm,
              children: [
                if (leading != null)
                  DsPlainIcon(
                    leading,
                    size: ds.space.xl,
                    color: hasError
                        ? colors.systemNegativeForegroundPrimary
                        : hasValue
                        ? iconColor ?? ds.brand.brandForegroundPrimary
                        : colors.globalForegroundSecondary,
                  ),
                Expanded(
                  child: hasValue
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DsText.footnote(
                              label,
                              color: hasError
                                  ? colors.systemNegativeForegroundPrimary
                                  : colors.globalForegroundPrimary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            DsText.body(
                              value!,
                              color: colors.globalForegroundPrimary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        )
                      : DsText.body(
                          label,
                          color: hasError
                              ? colors.systemNegativeForegroundPrimary
                              : colors.globalForegroundSecondary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
                DsPlainIcon(
                  PhosphorIconsBold.caretDown,
                  size: ds.space.xl,
                  color: colors.globalForegroundSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
