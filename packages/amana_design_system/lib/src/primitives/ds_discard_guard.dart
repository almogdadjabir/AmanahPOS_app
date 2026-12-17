import 'package:flutter/widgets.dart';

import 'ds_confirm_sheet.dart';

/// Wraps a form so leaving it with unsaved input asks first: the system
/// back, the back gesture and the page's back button all go through
/// [PopScope]. Nothing is asked while [isDirty] is false.
///
/// A programmatic `Navigator.pop()` (after a successful save) is not
/// intercepted, so a finished save never asks.
class DsDiscardGuard extends StatelessWidget {
  const DsDiscardGuard({
    required this.isDirty,
    required this.title,
    required this.discardLabel,
    required this.keepLabel,
    required this.child,
    this.message,
    super.key,
  });

  final bool isDirty;
  final String title;
  final String? message;
  final String discardLabel;
  final String keepLabel;
  final Widget child;

  Future<void> _ask(BuildContext context) async {
    // The keyboard of a field must not outlive the question.
    FocusManager.instance.primaryFocus?.unfocus();
    final navigator = Navigator.of(context);
    final discard = await showDsConfirmSheet(
      context,
      title: title,
      message: message,
      confirmLabel: discardLabel,
      cancelLabel: keepLabel,
      isDestructive: true,
    );
    if (discard && context.mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _ask(context);
      },
      child: child,
    );
  }
}
