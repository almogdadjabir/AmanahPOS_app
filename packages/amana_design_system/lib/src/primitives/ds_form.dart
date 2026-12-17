import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_divider.dart';
import 'ds_icon.dart';
import 'ds_pressable.dart';
import 'ds_scope.dart';
import 'ds_switch.dart';
import 'ds_text.dart';
import 'ds_field_scroll_padding.dart';

/// Inset grouped form card (iOS Settings): rounded surface, hairlines inset
/// from the start. Children are [DsFormRow]s or any widget.
class DsFormGroup extends StatelessWidget {
  const DsFormGroup({required this.children, this.header, this.footer, super.key});

  final List<Widget> children;
  final String? header;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final shape = DsShape.rounded(ds.radius.xl);
    // A group in a sheet is flat and adds no inset of its own: the sheet
    // pads its content once. See [DsSheetScope].
    final flat = DsSheetScope.of(context);
    final inset = flat ? 0.0 : ds.space.md;
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i < children.length - 1)
            Padding(
              padding: EdgeInsetsDirectional.only(start: inset),
              child: const DsDivider(),
            ),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(inset, 0, inset, ds.space.xs),
            child: DsText.footnote(header!, color: ds.color.globalForegroundSecondary),
          ),
        if (flat)
          rows
        else
          DecoratedBox(
            decoration: ShapeDecoration(color: ds.color.globalBackgroundElevated, shape: shape),
            child: ClipPath(
              clipper: ShapeBorderClipper(shape: shape),
              child: rows,
            ),
          ),
        if (footer != null)
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(inset, ds.space.xs, inset, 0),
            child: DsText.footnote(footer!, color: ds.color.globalForegroundSecondary),
          ),
      ],
    );
  }
}

/// One form row: fixed-width [label] at the start, [child] filling the rest.
class DsFormRow extends StatelessWidget {
  const DsFormRow({
    required this.child,
    this.label,
    this.labelWidth = 104,
    this.onTap,
    this.hasChevron = false,
    this.minHeight = 52,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    super.key,
  });

  final Widget child;
  final String? label;
  final double labelWidth;
  final VoidCallback? onTap;
  final bool hasChevron;
  final double minHeight;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final isTop = crossAxisAlignment == CrossAxisAlignment.start;

    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: ds.space(minHeight)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: DsSheetScope.of(context) ? 0 : ds.space.md),
        child: Row(
          crossAxisAlignment: crossAxisAlignment,
          children: [
            if (label != null) ...[
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: ds.space(labelWidth)),
                child: Padding(
                  padding: EdgeInsets.only(top: isTop ? ds.space(14) : 0),
                  child: DsText.body(label!, maxLines: 1),
                ),
              ),
              SizedBox(width: ds.space.xs),
            ],
            Expanded(child: child),
            if (hasChevron) ...[
              SizedBox(width: ds.space.xs),
              DsIcon(
                PhosphorIconsRegular.caretRight,
                size: 18,
                color: ds.color.globalForegroundDisabled,
                mirrorInRtl: true,
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return row;
    return DsPressable(onPressed: onTap, child: row);
  }
}

/// Borderless text input that lives inside a [DsFormRow].
class DsRowTextField extends StatelessWidget {
  const DsRowTextField({
    required this.controller,
    this.hint,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.isNumeric = false,
    this.maxLines = 1,
    this.suffix,
    this.textCapitalization = TextCapitalization.sentences,
    this.semanticLabel,
    this.textAlign,
    super.key,
  });

  final TextEditingController controller;
  final String? hint;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final bool isNumeric;
  final int maxLines;
  final String? suffix;
  final TextCapitalization textCapitalization;
  final String? semanticLabel;

  /// Overrides the default (numbers at the end, text at the start).
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final style = ds.text.body.copyWith(
      color: ds.color.globalForegroundPrimary,
      fontFeatures: isNumeric ? const [FontFeature.tabularFigures()] : null,
    );

    final field = Semantics(
      label: semanticLabel ?? hint,
      child: TextField(
        scrollPadding: dsFieldScrollPadding(context),
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        maxLines: maxLines,
        minLines: maxLines > 1 ? 3 : 1,
        keyboardType:
            keyboardType ??
            (isNumeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text),
        textInputAction: textInputAction ?? TextInputAction.next,
        textCapitalization: isNumeric ? TextCapitalization.none : textCapitalization,
        inputFormatters: inputFormatters,
        textAlign: textAlign ?? (isNumeric ? TextAlign.end : TextAlign.start),
        textDirection: isNumeric ? TextDirection.ltr : null,
        cursorColor: ds.brand.brandBackgroundPrimary,
        style: style,
        decoration: InputDecoration(
          isCollapsed: true,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: maxLines > 1 ? ds.space(14) : 0),
          hintText: hint,
          hintStyle: style.copyWith(color: ds.color.globalForegroundTertiary),
        ),
      ),
    );

    if (suffix == null) return field;
    return Row(
      children: [
        Expanded(child: field),
        SizedBox(width: ds.space.xs),
        DsText.subheadline(suffix!, color: ds.color.globalForegroundTertiary),
      ],
    );
  }
}

/// Value shown inside a [DsFormRow] that opens a picker.
class DsRowValue extends StatelessWidget {
  const DsRowValue(
    this.text, {
    this.isPlaceholder = false,
    this.isNumeric = false,
    this.leading,
    this.color,
    super.key,
  });

  final String text;
  final bool isPlaceholder;
  final bool isNumeric;
  final Widget? leading;

  /// Overrides the secondary value colour (e.g. a negative amount).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final style = ds.text.body.copyWith(
      color: color ?? (isPlaceholder ? ds.color.globalForegroundTertiary : ds.color.globalForegroundSecondary),
      fontFeatures: isNumeric ? const [FontFeature.tabularFigures()] : null,
    );

    return Row(
      children: [
        if (leading != null) ...[leading!, SizedBox(width: ds.space.xs)],
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: isNumeric ? TextAlign.end : TextAlign.start,
            textDirection: isNumeric ? TextDirection.ltr : null,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// Row with a title, an optional hint line and a [DsSwitch] at the end.
class DsSwitchRow extends StatelessWidget {
  const DsSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: ds.space(64)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: DsSheetScope.of(context) ? 0 : ds.space.md,
          vertical: ds.space.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DsText.body(title),
                  if (subtitle != null)
                    Padding(
                      padding: EdgeInsets.only(top: ds.space(2)),
                      child: DsText.footnote(subtitle!, color: ds.color.globalForegroundTertiary),
                    ),
                ],
              ),
            ),
            SizedBox(width: ds.space.sm),
            DsSwitch(value: value, onChanged: onChanged, semanticLabel: title),
          ],
        ),
      ),
    );
  }
}
