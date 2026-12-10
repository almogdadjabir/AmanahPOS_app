import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import 'ds_field_frame.dart';
import 'ds_plain_icon.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';
import 'ds_field_scroll_padding.dart';

/// Phone number row: tappable country chip (flag, dial code, caret), a hairline
/// and the number field, in one rounded frame. Always laid out left to right,
/// like a number. The caller owns the country list and the number formatting.
class DsPhoneField extends StatefulWidget {
  const DsPhoneField({
    required this.controller,
    required this.focusNode,
    required this.flag,
    required this.dialCode,
    required this.hint,
    required this.onCountryTap,
    this.onSubmitted,
    this.errorText,
    this.inputFormatters,
    this.autofocus = false,
    this.countrySemanticLabel,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String flag;
  final String dialCode;
  final String hint;
  final VoidCallback onCountryTap;
  final VoidCallback? onSubmitted;

  /// Shown under the row (the frame's error banner) and turns the frame red.
  final String? errorText;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;
  final String? countrySemanticLabel;

  static const double _height = 60;
  static const double _dividerHeight = 32;

  @override
  State<DsPhoneField> createState() => _DsPhoneFieldState();
}

class _DsPhoneFieldState extends State<DsPhoneField> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(DsPhoneField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocus);
      widget.focusNode.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    super.dispose();
  }

  void _onFocus() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;
    final number = ds.text.title3.copyWith(
      color: colors.globalForegroundPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: DsFieldFrame(
        isElevated: true,
        isFocused: widget.focusNode.hasFocus,
        errorText: widget.errorText,
        padding: EdgeInsets.zero,
        child: SizedBox(
          height: ds.space(DsPhoneField._height),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: widget.countrySemanticLabel,
                child: DsPressable(
                  onPressed: widget.onCountryTap,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                    child: ExcludeSemantics(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: ds.space.xs,
                        children: [
                          DsText.title3(widget.flag),
                          DsText.headline(widget.dialCode),
                          DsPlainIcon(
                            PhosphorIconsRegular.caretDown,
                            size: ds.space(14),
                            color: colors.globalForegroundTertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 1,
                height: ds.space(DsPhoneField._dividerHeight),
                child: ColoredBox(color: colors.globalBackgroundMuted),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                  child: TextSelectionTheme(
                    data: TextSelectionThemeData(cursorColor: ds.brand.brandForegroundPrimary),
                    child: TextField(
                      scrollPadding: dsFieldScrollPadding(context),
                      controller: widget.controller,
                      focusNode: widget.focusNode,
                      autofocus: widget.autofocus,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      inputFormatters: widget.inputFormatters,
                      onSubmitted: (_) => widget.onSubmitted?.call(),
                      style: number,
                      // collapsed() only nulls the generic `border`; the
                      // per-state ones stay null and would otherwise be
                      // backfilled from the app's own Material theme,
                      // drawing a second border this frame never asked for.
                      decoration:
                          InputDecoration.collapsed(
                            hintText: widget.hint,
                            hintTextDirection: TextDirection.ltr,
                            hintStyle: number.copyWith(color: colors.globalForegroundDisabled),
                          ).copyWith(
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
