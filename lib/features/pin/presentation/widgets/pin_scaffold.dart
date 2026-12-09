import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Shared layout for the PIN screens: optional header (avatar or mark), title,
/// one line of subtitle (red during a lockout), the PIN field, and the pad
/// sitting in thumb reach. Hardware-keyboard digits and backspace work too.
class PinScaffold extends StatefulWidget {
  const PinScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.entered,
    required this.onDigit,
    required this.onBackspace,
    this.length = 4,
    this.header,
    this.errorText,
    this.isSuccess = false,
    this.isEnabled = true,
    this.subtitleIsError = false,
    this.footer,
    this.onCancel,
    this.cancelLabel,
    this.actionIcon,
    this.onAction,
    this.actionLabel,
    this.deleteLabel,
  });

  final Widget? header;
  final String title;
  final String subtitle;

  /// The digits typed so far.
  final String entered;
  final int length;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  /// Shown in the PIN field's error banner; the field shakes while non-null.
  final String? errorText;
  final bool isSuccess;

  /// Keys do nothing while false (lockout, success).
  final bool isEnabled;

  /// Shows [subtitle] in the error colour (used for the lockout countdown).
  final bool subtitleIsError;
  final Widget? footer;

  /// Shows a Cancel button at the top for screens opened on top of another
  /// one (change PIN).
  final VoidCallback? onCancel;
  final String? cancelLabel;

  /// Bottom-left key (Face ID / fingerprint). Null leaves it empty.
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final String? actionLabel;
  final String? deleteLabel;

  @override
  State<PinScaffold> createState() => _PinScaffoldState();
}

class _PinScaffoldState extends State<PinScaffold> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      widget.onBackspace();
      return KeyEventResult.handled;
    }
    final label = event.character;
    if (label != null && label.length == 1 && '0123456789'.contains(label)) {
      widget.onDigit(label);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final enabled = widget.isEnabled && !widget.isSuccess;
    final hasAction = widget.actionIcon != null && widget.onAction != null;

    return DsScreen(
      child: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _onKey,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: ds.space.xl),
                    child: Column(
                      children: [
                        if (widget.onCancel != null)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: DsButton.ghost(
                              label: widget.cancelLabel ?? '',
                              onPressed: widget.onCancel!,
                            ),
                          ),
                        DsGap.v(
                          widget.onCancel != null
                              ? ds.space.xs2
                              : widget.header == null
                              ? ds.space(46)
                              : ds.space.xl3,
                        ),
                        if (widget.header != null) ...[
                          widget.header!,
                          DsGap.v(ds.space.md),
                        ],
                        DsText.title2(widget.title, align: TextAlign.center),
                        DsGap.v(ds.space.xs),
                        SizedBox(
                          height: ds.space(22),
                          child: AnimatedSwitcher(
                            duration: DsDuration.quick,
                            child: KeyedSubtree(
                              key: ValueKey(widget.subtitle),
                              child: DsText.subheadline(
                                widget.subtitle,
                                align: TextAlign.center,
                                color: widget.subtitleIsError
                                    ? ds.color.systemNegativeForegroundPrimary
                                    : ds.color.globalForegroundSecondary,
                              ),
                            ),
                          ),
                        ),
                        DsGap.v(ds.space.xl),
                        DsPinField(
                          value: widget.entered,
                          length: widget.length,
                          isSuccess: widget.isSuccess,
                          errorText: widget.errorText,
                        ),
                        const Spacer(),
                        DsKeypad(
                          onDigit: enabled ? widget.onDigit : null,
                          onBackspace: enabled && widget.entered.isNotEmpty
                              ? widget.onBackspace
                              : null,
                          backspaceSemanticLabel: widget.deleteLabel,
                          action: hasAction && enabled
                              ? widget.actionIcon
                              : null,
                          onAction: hasAction && enabled
                              ? widget.onAction
                              : null,
                          actionSemanticLabel: widget.actionLabel,
                        ),
                        SizedBox(
                          height: ds.space(64),
                          child: Center(child: widget.footer),
                        ),
                        DsGap.v(ds.space.md),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
