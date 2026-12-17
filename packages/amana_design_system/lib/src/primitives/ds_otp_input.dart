import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_strings.dart';
import 'ds_field_frame.dart';
import 'ds_field_scroll_padding.dart';

enum _Mode { digits, alphanumeric }

class DsOtpInput extends StatefulWidget {
  const DsOtpInput._({
    required this.value,
    required this.onChanged,
    required _Mode mode,
    required this.onCompleted,
    required this.length,
    required this.errorText,
    required this.isSuccess,
    required this.isLoading,
    required this.autofocus,
    required this.focusNode,
    super.key,
  }) : _mode = mode,
       assert(length == 4 || length == 6, 'DsOtpInput supports 4 or 6 slots');

  const DsOtpInput.digits({
    required String value,
    required ValueChanged<String> onChanged,
    ValueChanged<String>? onCompleted,
    int length = 6,
    String? errorText,
    bool isSuccess = false,
    bool isLoading = false,
    bool autofocus = false,
    FocusNode? focusNode,
    Key? key,
  }) : this._(
         value: value,
         onChanged: onChanged,
         mode: _Mode.digits,
         onCompleted: onCompleted,
         length: length,
         errorText: errorText,
         isSuccess: isSuccess,
         isLoading: isLoading,
         autofocus: autofocus,
         focusNode: focusNode,
         key: key,
       );

  const DsOtpInput.alphanumeric({
    required String value,
    required ValueChanged<String> onChanged,
    ValueChanged<String>? onCompleted,
    int length = 6,
    String? errorText,
    bool isSuccess = false,
    bool isLoading = false,
    bool autofocus = false,
    FocusNode? focusNode,
    Key? key,
  }) : this._(
         value: value,
         onChanged: onChanged,
         mode: _Mode.alphanumeric,
         onCompleted: onCompleted,
         length: length,
         errorText: errorText,
         isSuccess: isSuccess,
         isLoading: isLoading,
         autofocus: autofocus,
         focusNode: focusNode,
         key: key,
       );

  final String value;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onCompleted;
  final int length;
  final String? errorText;
  final bool isSuccess;
  final bool isLoading;

  final bool autofocus;
  final FocusNode? focusNode;
  final _Mode _mode;

  @override
  State<DsOtpInput> createState() => _DsOtpInputState();
}

class _DsOtpInputState extends State<DsOtpInput> {
  static const double _slotWidth = 38;
  static const String _emptySlot = '•';
  static final RegExp _alphanumeric = RegExp('[A-Za-z0-9]');
  static const List<FontFeature> _figures = [
    FontFeature('ss01'),
    FontFeature.slashedZero(),
    FontFeature.liningFigures(),
    FontFeature.tabularFigures(),
  ];

  late final TextEditingController _controller = TextEditingController(text: widget.value);
  late final FocusNode _focusNode = widget.focusNode ?? FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(DsOtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    if (widget.focusNode == null) _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  void _onChanged(String text) {
    widget.onChanged(text);
    if (text.length != widget.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = _controller.text;
      if (current.length != widget.length) return;
      TextInput.finishAutofillContext();
      widget.onCompleted?.call(current);
    });
  }

  // Digits and keypads keep their left-to-right order in every locale: a code
  // typed 1-2-3 must read 1-2-3, and the pad matches every phone's pad.
  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: _buildLtr(context));

  Widget _buildLtr(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;
    final value = widget.value;
    final invisible = colors.globalForegroundPrimary.withValues(alpha: DsOpacity.o0);
    final filled = switch ((widget.errorText, widget.isSuccess, widget.isLoading)) {
      (_, _, true) => colors.globalForegroundDisabled,
      (final String _, _, false) => colors.systemNegativeForegroundSecondary,
      (null, true, false) => colors.systemPositiveForegroundPrimary,
      (null, false, false) => colors.globalForegroundPrimary,
    };
    final isFocused = _focusNode.hasFocus && !widget.isLoading;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focusNode.requestFocus(),
      child: DsFieldFrame(
        isElevated: true,
        isFocused: isFocused,
        errorText: widget.errorText,
        padding: EdgeInsets.symmetric(
          horizontal: context.ds.space.xl,
          vertical: context.ds.space.md,
        ),
        child: Stack(
          children: [
            ExcludeSemantics(
              // On a narrow phone (320 dp) the six slots scale down together
              // instead of running off the field.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: context.ds.space.xs,
                  children: [
                    for (var index = 0; index < widget.length; index++)
                      SizedBox(
                        width: _slotWidth,
                        child: Text(
                          index < value.length ? value[index] : _emptySlot,
                          textAlign: TextAlign.center,
                          style: ds.text.largeTitle.copyWith(
                            color: index < value.length
                                ? filled
                                : isFocused && index == value.length
                                ? ds.brand.brandForegroundPrimary
                                : colors.globalForegroundDisabled,
                            fontFeatures: _figures,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: TextSelectionTheme(
                data: TextSelectionThemeData(cursorColor: invisible, selectionColor: invisible),
                child: AutofillGroup(
                  child: Semantics(
                    label: DsStringsScope.of(context).smsCode,
                    child: TextField(
                      scrollPadding: dsFieldScrollPadding(context),
                      controller: _controller,
                      style: ds.text.largeTitle.copyWith(color: invisible),
                      focusNode: _focusNode,
                      autofocus: widget.autofocus,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      keyboardType: switch (widget._mode) {
                        _Mode.digits => TextInputType.number,
                        _Mode.alphanumeric => TextInputType.visiblePassword,
                      },
                      textInputAction: TextInputAction.done,
                      enableSuggestions: false,
                      autocorrect: false,
                      showCursor: false,
                      selectionControls: desktopTextSelectionHandleControls,
                      magnifierConfiguration: TextMagnifierConfiguration.disabled,
                      maxLength: widget.length,
                      inputFormatters: [
                        if (widget.isLoading) const _Frozen(),
                        switch (widget._mode) {
                          _Mode.digits => const _LatinDigits(),
                          _Mode.alphanumeric => FilteringTextInputFormatter.allow(_alphanumeric),
                        },
                      ],
                      // collapsed() only nulls the generic `border`; the
                      // per-state ones stay null and would otherwise be
                      // backfilled from the app's own Material theme,
                      // drawing a second border this frame never asked for.
                      decoration: const InputDecoration.collapsed(hintText: null).copyWith(
                        counterText: '',
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                      ),
                      onChanged: _onChanged,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Arabic-Indic / Persian digits to ASCII, then digits only. An SMS or a
/// keyboard in Arabic mode would otherwise be silently emptied by
/// `digitsOnly`, and a pasted "123 456" keeps just its digits.
class _LatinDigits extends TextInputFormatter {
  const _LatinDigits();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final b = StringBuffer();
    for (final r in newValue.text.runes) {
      if (r >= 0x0660 && r <= 0x0669) {
        b.writeCharCode(0x30 + r - 0x0660);
      } else if (r >= 0x06F0 && r <= 0x06F9) {
        b.writeCharCode(0x30 + r - 0x06F0);
      } else if (r >= 0x30 && r <= 0x39) {
        b.writeCharCode(r);
      }
    }
    final text = b.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _Frozen extends TextInputFormatter {
  const _Frozen();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      oldValue;
}
