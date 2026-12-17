import 'package:flutter/material.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_field_scroll_padding.dart';

/// A short number typed inside a list row (a counted quantity). A small
/// filled box with a one-word [placeholder] that shows while it is empty;
/// [DsTextInput]'s floating label does not fit this width.
class DsNumberField extends StatelessWidget {
  const DsNumberField({
    required this.controller,
    required this.placeholder,
    required this.semanticLabel,
    this.onChanged,
    this.hasError = false,
    this.expand = false,
    super.key,
  });

  final TextEditingController controller;
  final String placeholder;
  final String semanticLabel;
  final ValueChanged<String>? onChanged;
  final bool hasError;

  /// Fills the available width instead of the compact 88: for amounts that
  /// can run to millions.
  final bool expand;

  static const double _width = 88;
  static const double _height = 44;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    final accent = hasError ? c.systemNegativeForegroundPrimary : ds.brand.brandForegroundPrimary;
    final radius = BorderRadius.circular(ds.radius.md);
    DsInputBorder border(Color color, [double width = 1]) => DsInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: color, width: width),
    );

    return SizedBox(
      width: expand ? double.infinity : ds.space(_width),
      height: ds.space(_height),
      child: Semantics(
        label: semanticLabel,
        child: TextSelectionTheme(
          data: TextSelectionThemeData(
            cursorColor: accent,
            selectionColor: accent.withValues(alpha: DsOpacity.o30),
            selectionHandleColor: accent,
          ),
          child: TextField(
            scrollPadding: dsFieldScrollPadding(context),
            controller: controller,
            onChanged: onChanged,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            // Digits and the decimal point read left to right in every language.
            textDirection: TextDirection.ltr,
            expands: true,
            maxLines: null,
            minLines: null,
            cursorColor: accent,
            style: ds.text.title3.copyWith(color: c.globalForegroundPrimary),
            decoration: InputDecoration(
              isDense: true,
              hintText: placeholder,
              hintStyle: ds.text.subheadline.copyWith(color: c.globalForegroundTertiary),
              filled: true,
              fillColor: c.globalBackgroundMuted,
              contentPadding: EdgeInsets.symmetric(horizontal: ds.space.xs2),
              border: border(Colors.transparent),
              enabledBorder: border(hasError ? accent : Colors.transparent),
              focusedBorder: border(accent, 2),
            ),
          ),
        ),
      ),
    );
  }
}
