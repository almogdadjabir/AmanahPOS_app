import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import 'ds_beautiful_icon.dart';
import 'ds_button.dart';
import 'ds_inline_alert.dart';
import 'ds_text.dart';

/// Centred placeholder for an empty list or search: glyph, title, optional
/// message and one action.
class DsEmptyView extends StatelessWidget {
  const DsEmptyView({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.tone = DsBeautifulIconTone.brand,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final DsBeautifulIconTone tone;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(ds.space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: ds.space.sm,
          children: [
            DsBeautifulIcon(icon, tone: tone, size: DsBeautifulIconSize.lg),
            Semantics(header: true, child: DsText.title3(title, align: TextAlign.center)),
            if (message != null)
              DsText.body(
                message!,
                align: TextAlign.center,
                color: ds.color.globalForegroundSecondary,
              ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: ds.space.xs),
              DsButton.primary(label: actionLabel, onPressed: onAction, size: DsButtonSize.md),
            ],
          ],
        ),
      ),
    );
  }
}

/// A failed load. Full-page by default (centred, with Retry); [DsErrorView.inline]
/// is a [DsInlineAlert] for a banner above content that is still usable.
class DsErrorView extends StatelessWidget {
  const DsErrorView({
    required this.title,
    this.message,
    this.retryLabel,
    this.onRetry,
    this.icon = PhosphorIconsBold.warningCircle,
    super.key,
  }) : isInline = false;

  const DsErrorView.inline({
    required this.title,
    this.message,
    this.retryLabel,
    this.onRetry,
    super.key,
  }) : icon = PhosphorIconsBold.warningCircle,
       isInline = true;

  final String title;
  final String? message;
  final String? retryLabel;
  final VoidCallback? onRetry;
  final IconData icon;
  final bool isInline;

  @override
  Widget build(BuildContext context) {
    if (isInline) {
      return DsInlineAlert.negative(
        title: title,
        message: message ?? title,
        actionLabel: retryLabel,
        onAction: onRetry,
      );
    }
    return DsEmptyView(
      icon: icon,
      title: title,
      message: message,
      actionLabel: retryLabel,
      onAction: onRetry,
      tone: DsBeautifulIconTone.negative,
    );
  }
}
