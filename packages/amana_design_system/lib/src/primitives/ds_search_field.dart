import 'package:flutter/material.dart';
import 'ds_plain_icon.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_pressable.dart';
import 'ds_field_scroll_padding.dart';

class DsSearchField extends StatefulWidget {
  const DsSearchField({
    this.placeholder,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.isClearable = true,
    this.keyboardType,
    this.inputFormatters,
    this.enabled = true,
    this.showSearchIcon = true,
    this.leading,
    this.trailing,
    this.placeholderColor,
    this.fillColor,
    super.key,
  }) : _onTap = null;

  const DsSearchField.trigger({
    required String this.placeholder,
    required VoidCallback onTap,
    super.key,
  }) : _onTap = onTap,
       controller = null,
       focusNode = null,
       onChanged = null,
       onSubmitted = null,
       autofocus = false,
       isClearable = false,
       keyboardType = null,
       inputFormatters = null,
       enabled = true,
       showSearchIcon = true,
       leading = null,
       trailing = null,
       placeholderColor = null,
       fillColor = null;

  final String? placeholder;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final bool isClearable;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final bool showSearchIcon;
  final Widget? leading;
  final Widget? trailing;

  /// Defaults to the tertiary grey.
  final Color? placeholderColor;

  /// Defaults to the muted grey; white on a grey sheet.
  final Color? fillColor;
  final VoidCallback? _onTap;

  @override
  State<DsSearchField> createState() => _DsSearchFieldState();
}

class _DsSearchFieldState extends State<DsSearchField> {
  static const double _height = 44;
  static const double _iconSize = DsSpace.xl;

  TextEditingController? _ownController;
  late bool _isEmpty;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _isEmpty = _controller.text.isEmpty;
    _controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(DsSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == oldWidget.controller) return;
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

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _ownController?.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final isEmpty = _controller.text.isEmpty;
    if (isEmpty == _isEmpty) return;
    setState(() => _isEmpty = isEmpty);
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget._onTap;
    if (onTap != null) return _buildTrigger(context, onTap);

    final ds = context.ds;
    final colors = ds.color;
    final l10n = MaterialLocalizations.of(context);
    final accent = ds.brand.brandForegroundPrimary;

    return _frame(
      context,
      Expanded(
        child: TextSelectionTheme(
          data: TextSelectionThemeData(
            cursorColor: accent,
            selectionColor: accent.withValues(alpha: DsOpacity.o30),
            selectionHandleColor: accent,
          ),
          child: Semantics(
            label: _isEmpty ? null : widget.placeholder ?? l10n.searchFieldLabel,
            child: TextField(
              scrollPadding: dsFieldScrollPadding(context),
              controller: _controller,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              maxLines: 1,
              textInputAction: TextInputAction.search,
              keyboardType: widget.keyboardType,
              inputFormatters: widget.inputFormatters,
              enabled: widget.enabled,
              style: ds.text.callout.copyWith(color: colors.globalForegroundPrimary),
              // collapsed() only nulls the generic `border`; the per-state
              // ones stay null and would otherwise be backfilled from the
              // app's own Material theme, drawing a second border this
              // frame never asked for.
              decoration:
                  InputDecoration.collapsed(
                    hintText: widget.placeholder ?? l10n.searchFieldLabel,
                    hintStyle: ds.text.callout.copyWith(
                      color: widget.placeholderColor ?? colors.globalForegroundTertiary,
                      // A quiet hint is also regular weight.
                      fontWeight: widget.placeholderColor == null ? null : FontWeight.w400,
                    ),
                  ).copyWith(
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                  ),
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
            ),
          ),
        ),
      ),
      trailing:
          widget.trailing ??
          (widget.isClearable && widget.enabled && !_isEmpty
              ? Semantics(
                  container: true,
                  button: true,
                  label: l10n.clearButtonTooltip,
                  child: DsPressable(
                    onPressed: _clear,
                    child: DsPlainIcon(
                      PhosphorIconsFill.xCircle,
                      size: _iconSize,
                      color: colors.globalForegroundTertiary,
                    ),
                  ),
                )
              : null),
    );
  }

  Widget _buildTrigger(BuildContext context, VoidCallback onTap) {
    final ds = context.ds;
    final placeholder = widget.placeholder!;

    return Semantics(
      container: true,
      button: true,
      label: placeholder,
      onTap: onTap,
      excludeSemantics: true,
      child: DsPressable(
        onPressed: onTap,
        excludeFromSemantics: true,
        child: _frame(
          context,
          Expanded(
            child: Text(
              placeholder,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ds.text.callout.copyWith(color: ds.color.globalForegroundTertiary),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame(BuildContext context, Widget content, {Widget? trailing}) {
    final ds = context.ds;
    final colors = ds.color;
    final radius = BorderRadius.circular(ds.radius.full);

    return Container(
      height: _height,
      padding: EdgeInsets.symmetric(horizontal: ds.space.xl),
      foregroundDecoration: ShapeDecoration(
        shape: DsShape.adaptive(
          borderRadius: radius,
          side: BorderSide(color: colors.strokeHcOnlyDefault, width: DsLayers.hairline(context)),
        ),
      ),
      decoration: ShapeDecoration(
        color: widget.fillColor ?? colors.globalBackgroundMuted,
        shape: DsShape.adaptive(borderRadius: radius),
      ),
      child: Row(
        spacing: ds.space.xs,
        children: [
          if (widget.leading case final leading?)
            leading
          else if (widget.showSearchIcon)
            ExcludeSemantics(
              child: DsPlainIcon(
                PhosphorIconsBold.magnifyingGlass,
                size: _iconSize,
                color: colors.globalForegroundTertiary,
              ),
            ),
          content,
          ?trailing,
        ],
      ),
    );
  }
}
