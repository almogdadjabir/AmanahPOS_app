import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/network/contract/api_error.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// iOS style action sheet for destructive confirmations: a title and message
/// card with one destructive action, and a separate Cancel card below.
/// Resolves to true when the destructive action is chosen.
///
/// Pass [onConfirm] when confirming starts async work: the confirm action
/// then shows a spinner, ignores further taps, and the sheet closes only when
/// it returns null (success). A returned message (or a thrown error) stays
/// in the sheet so the user can retry or cancel. Without it the sheet closes
/// at once (existing behaviour).
Future<bool> showAppConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  Future<String?> Function()? onConfirm,
}) async =>
    await showAppConfirmSheetChoice(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      onConfirm: onConfirm,
    ) ==
    AppConfirmChoice.confirm;

/// What the user picked in [showAppConfirmSheetChoice].
enum AppConfirmChoice { confirm, alternative, cancel }

/// [showAppConfirmSheet] with an optional non-destructive [alternativeLabel]
/// action shown above the destructive one (e.g. "Send now" next to
/// "Discard"). Dismissing the sheet is [AppConfirmChoice.cancel].
Future<AppConfirmChoice> showAppConfirmSheetChoice(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? alternativeLabel,
  Future<String?> Function()? onConfirm,
}) async {
  final result = await showModalBottomSheet<AppConfirmChoice>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    elevation: 0,
    useSafeArea: true,
    // Long messages (e.g. the merge breakdown) get the room they need and
    // scroll inside the card instead of overflowing.
    isScrollControlled: true,
    builder: (_) => _ConfirmSheet(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      alternativeLabel: alternativeLabel,
      onConfirm: onConfirm,
    ),
  );
  return result ?? AppConfirmChoice.cancel;
}

class _ConfirmSheet extends StatefulWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final String? alternativeLabel;
  final Future<String?> Function()? onConfirm;

  const _ConfirmSheet({
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.alternativeLabel,
    this.onConfirm,
  });

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  /// A choice is in flight (async confirm) or already made: every further
  /// tap is ignored, so a double tap can never pop a second route.
  bool _locked = false;
  bool _busy = false;
  String? _error;

  Future<void> _choose(AppConfirmChoice choice, bool destructive) async {
    if (_locked) return;
    _locked = true;
    if (destructive) HapticFeedback.mediumImpact();

    final run = widget.onConfirm;
    if (choice != AppConfirmChoice.confirm || run == null) {
      Navigator.of(context).pop(choice);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    String? failure;
    try {
      failure = await run();
    } catch (_) {
      failure = const ApiError().userMessage;
    }
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop(choice);
      return;
    }
    setState(() {
      _busy = false;
      _locked = false;
      _error = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? colors.surfaceRaised : colors.surface;

    Widget group(List<Widget> children) => DecoratedBox(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );

    Widget action(
      String label, {
      required bool destructive,
      required AppConfirmChoice choice,
      bool bold = false,
      bool spinner = false,
    }) {
      return Semantics(
        button: true,
        enabled: !_busy,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _busy ? null : () => _choose(choice, destructive),
          child: SizedBox(
            height: 57,
            child: Center(
              child: spinner
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: destructive ? colors.danger : colors.primary,
                      ),
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                        color: _busy
                            ? colors.disabled
                            : destructive
                            ? colors.danger
                            : colors.primary,
                      ),
                    ),
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: group([
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Column(
                      children: [
                        Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.message,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: colors.textHint,
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              key: const ValueKey('confirm-sheet-error'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: colors.danger,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (widget.alternativeLabel != null) ...[
                  Divider(height: 0.5, thickness: 0.5, color: colors.border),
                  action(
                    widget.alternativeLabel!,
                    destructive: false,
                    choice: AppConfirmChoice.alternative,
                  ),
                ],
                Divider(height: 0.5, thickness: 0.5, color: colors.border),
                action(
                  widget.confirmLabel,
                  destructive: true,
                  choice: AppConfirmChoice.confirm,
                  spinner: _busy,
                ),
              ]),
            ),
            const SizedBox(height: 8),
            group([
              action(
                context.tr.cancel,
                destructive: false,
                choice: AppConfirmChoice.cancel,
                bold: true,
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
