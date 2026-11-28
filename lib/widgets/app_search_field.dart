import 'dart:async';

import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';

/// iOS style search field: 38pt, radius 11, tinted fill, magnifier, clear
/// button while typing and an optional trailing action (barcode scan).
class AppSearchField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final FocusNode? focusNode;

  /// Wait this long after the last keystroke before [onChanged] fires (null =
  /// every keystroke, the old behaviour). Clearing and submitting fire at
  /// once. Use ~250ms for fields that query a database or the network.
  final Duration? debounce;

  const AppSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
    this.actionIcon,
    this.onAction,
    this.focusNode,
    this.debounce,
  });

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  Timer? _timer;
  late bool _hasText = widget.controller.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(AppSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_rebuild);
      widget.controller.addListener(_rebuild);
      _hasText = widget.controller.text.isNotEmpty;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_rebuild);
    super.dispose();
  }

  // Rebuild only when the clear button toggles, not on every keystroke.
  void _rebuild() {
    final has = widget.controller.text.isNotEmpty;
    if (mounted && has != _hasText) setState(() => _hasText = has);
  }

  void _changed(String value) {
    final cb = widget.onChanged;
    final d = widget.debounce;
    if (cb == null) return;
    if (d == null) return cb(value);
    _timer?.cancel();
    _timer = Timer(d, () => cb(value));
  }

  void _submitted(String value) {
    // Enter flushes a pending debounced change instead of waiting for it.
    if (_timer?.isActive ?? false) {
      _timer!.cancel();
      widget.onChanged?.call(value);
    }
    widget.onSubmitted?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasText = _hasText;

    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: colors.textPrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(11),
      ),
      padding: const EdgeInsetsDirectional.only(start: 10, end: 4),
      child: Row(
        children: [
          Icon(
            PhosphorIconsRegular.magnifyingGlass,
            size: 18,
            color: colors.textHint,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              onChanged: _changed,
              onSubmitted: _submitted,
              textInputAction: TextInputAction.search,
              cursorColor: colors.primary,
              style: TextStyle(
                fontSize: 17,
                height: 1.2,
                color: colors.textPrimary,
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                hintText: widget.hint,
                hintStyle: TextStyle(
                  fontSize: 17,
                  height: 1.2,
                  color: colors.textHint,
                ),
              ),
            ),
          ),
          if (hasText)
            Pressable(
              semanticLabel: context.tr.clearSearch,
              onTap: () {
                _timer?.cancel();
                widget.controller.clear();
                widget.onChanged?.call('');
              },
              child: SizedBox(
                width: 30,
                height: 30,
                child: Icon(
                  PhosphorIconsFill.xCircle,
                  size: 18,
                  color: colors.textHint,
                ),
              ),
            )
          else if (widget.actionIcon != null)
            Pressable(
              onTap: widget.onAction,
              child: SizedBox(
                width: 30,
                height: 30,
                child: Icon(
                  widget.actionIcon,
                  size: 20,
                  color: colors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
