import 'package:flutter/material.dart';
import 'ds_plain_icon.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_strings.dart';
import 'ds_field_frame.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';
import 'ds_field_scroll_padding.dart';

class DsTextInput extends StatefulWidget {
  const DsTextInput({
    required this.label,
    this.initialValue,
    this.placeholder,
    this.icon,
    this.controller,
    this.focusNode,
    this.errorText,
    this.isElevated = false,
    this.isClearable = true,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.readOnly = false,
    this.autofocus = false,
    this.obscureText = false,
    this.onToggleObscure,
    this.prefixText,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.enableInteractiveSelection = true,
    super.key,
  });

  final String label;
  final String? initialValue;

  final String? placeholder;
  final IconData? icon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? errorText;
  final bool isElevated;
  final bool isClearable;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool readOnly;
  final bool autofocus;
  final bool obscureText;
  final VoidCallback? onToggleObscure;
  final String? prefixText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final List<String>? autofillHints;
  final bool enableInteractiveSelection;

  @override
  State<DsTextInput> createState() => _DsTextInputState();
}

class _DsTextInputState extends State<DsTextInput> {
  static const double _expandedPaddingY = 10;

  TextEditingController? _ownController;
  FocusNode? _ownFocusNode;
  late bool _isEmpty;

  TextEditingController get _controller =>
      widget.controller ??
      (_ownController ??= TextEditingController(text: widget.initialValue ?? ''));

  FocusNode get _focusNode => widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  bool get _isExpanded => _focusNode.hasFocus || !_isEmpty;

  @override
  void initState() {
    super.initState();
    _isEmpty = _controller.text.isEmpty;
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(DsTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_onTextChanged);
      if (widget.controller == null) {
        _ownController = TextEditingController.fromValue(oldWidget.controller!.value);
      } else {
        _ownController?.dispose();
        _ownController = null;
      }
      _controller.addListener(_onTextChanged);
      _isEmpty = _controller.text.isEmpty;
    }
    if (widget.focusNode != oldWidget.focusNode) {
      (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_onFocusChanged);
      if (widget.focusNode != null) {
        _ownFocusNode?.dispose();
        _ownFocusNode = null;
      }
      _focusNode.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final isEmpty = _controller.text.isEmpty;
    if (isEmpty == _isEmpty) return;
    setState(() => _isEmpty = isEmpty);
  }

  void _onFocusChanged() => setState(() {});

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  void _handleTap() {
    if (!_focusNode.hasFocus) _focusNode.requestFocus();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;
    final hasError = widget.errorText != null;
    final expanded = _isExpanded;
    final labelColor = hasError
        ? colors.systemNegativeForegroundPrimary
        : colors.globalForegroundSecondary;
    final accent = hasError
        ? colors.systemNegativeForegroundPrimary
        : ds.brand.brandForegroundPrimary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: DsFieldFrame(
        isElevated: widget.isElevated,
        isFocused: !widget.readOnly && _focusNode.hasFocus,
        errorText: widget.errorText,
        padding: EdgeInsets.symmetric(
          horizontal: ds.space.xl,
          vertical: expanded ? ds.space(_expandedPaddingY) : ds.space.md,
        ),
        child: Row(
          spacing: ds.space.sm,
          children: [
            if (widget.icon != null)
              ExcludeSemantics(
                child: DsPlainIcon(
                  widget.icon,
                  size: ds.space.xl,
                  color: hasError
                      ? colors.systemNegativeForegroundPrimary
                      : expanded
                      ? ds.brand.brandForegroundPrimary
                      : colors.globalForegroundSecondary,
                ),
              ),
            Expanded(child: MergeSemantics(child: _textLayout(ds, labelColor, accent, expanded))),
            if (widget.onToggleObscure != null)
              Semantics(
                container: true,
                button: true,
                toggled: !widget.obscureText,
                label: DsStringsScope.of(context).showPassword,
                child: DsPressable(
                  onPressed: widget.onToggleObscure,
                  child: DsPlainIcon(
                    widget.obscureText ? PhosphorIconsFill.eye : PhosphorIconsFill.eyeSlash,
                    size: ds.space.xl,
                    color: colors.globalForegroundTertiary,
                  ),
                ),
              )
            else if (widget.isClearable && !widget.readOnly && !_isEmpty)
              Semantics(
                container: true,
                button: true,
                label: MaterialLocalizations.of(context).clearButtonTooltip,
                child: DsPressable(
                  onPressed: _clear,
                  child: DsPlainIcon(
                    PhosphorIconsFill.xCircle,
                    size: ds.space.xl,
                    color: colors.globalForegroundTertiary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _textLayout(DsTokens ds, Color labelColor, Color accent, bool expanded) {
    final labelHeight = ds.text.footnote.fontSize! * ds.text.footnote.height!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (expanded)
          SizedBox(
            height: labelHeight - ds.space.xs2,
            child: OverflowBox(
              minHeight: labelHeight,
              maxHeight: labelHeight,
              alignment: AlignmentDirectional.topStart,
              child: DsText.footnote(
                widget.label,
                color: labelColor,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        TextSelectionTheme(
          data: TextSelectionThemeData(
            cursorColor: accent,
            selectionColor: accent.withValues(alpha: DsOpacity.o30),
            selectionHandleColor: accent,
          ),
          child: _withPrefix(
            ds,
            expanded,
            TextField(
              scrollPadding: dsFieldScrollPadding(context),
              controller: _controller,
              focusNode: _focusNode,
              // collapsed() only nulls the generic `border`; the per-state
              // ones stay null and would otherwise be backfilled from the
              // app's own Material theme, drawing a second border this
              // frame never asked for.
              decoration:
                  InputDecoration.collapsed(
                    hintText: expanded ? widget.placeholder : widget.label,
                    hintStyle: ds.text.body.copyWith(
                      color: expanded ? ds.color.globalForegroundDisabled : labelColor,
                    ),
                  ).copyWith(
                    counterText: '',
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                  ),
              style: ds.text.body.copyWith(color: ds.color.globalForegroundPrimary),
              maxLines: 1,
              enableInteractiveSelection: widget.enableInteractiveSelection,
              readOnly: widget.readOnly,
              autofocus: widget.autofocus,
              obscureText: widget.obscureText,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              inputFormatters: widget.inputFormatters,
              maxLength: widget.maxLength,
              textCapitalization: widget.textCapitalization,
              autofillHints: widget.autofillHints,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              onTap: widget.onTap,
            ),
          ),
        ),
      ],
    );
  }

  Widget _withPrefix(DsTokens ds, bool expanded, Widget field) {
    final prefix = widget.prefixText;
    if (prefix == null) return field;

    return Row(
      spacing: expanded ? ds.space.xs2 : 0,
      children: [
        if (expanded)
          Text(prefix, style: ds.text.body.copyWith(color: ds.color.globalForegroundSecondary))
        else
          const SizedBox.shrink(),
        Expanded(child: field),
      ],
    );
  }
}
