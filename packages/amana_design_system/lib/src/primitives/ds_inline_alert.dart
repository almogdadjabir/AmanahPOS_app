import 'package:flutter/widgets.dart';
import 'ds_plain_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import '../theme/ds_effects.dart';
import '../theme/ds_strings.dart';
import 'ds_button.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';

enum DsAlertTone { negative, positive, warning, info }

class DsInlineAlert extends StatelessWidget {
  const DsInlineAlert._({
    required this.message,
    required DsAlertTone tone,
    this.title,
    this.onDismiss,
    this.semanticLabel,
    this.actionLabel,
    this.onAction,
    super.key,
  }) : _tone = tone;

  const DsInlineAlert.negative({
    required String message,
    String? title,
    VoidCallback? onDismiss,
    String? semanticLabel,
    String? actionLabel,
    VoidCallback? onAction,
    Key? key,
  }) : this._(
         message: message,
         tone: DsAlertTone.negative,
         title: title,
         onDismiss: onDismiss,
         semanticLabel: semanticLabel,
         actionLabel: actionLabel,
         onAction: onAction,
         key: key,
       );

  const DsInlineAlert.positive({
    required String message,
    String? title,
    VoidCallback? onDismiss,
    String? semanticLabel,
    String? actionLabel,
    VoidCallback? onAction,
    Key? key,
  }) : this._(
         message: message,
         tone: DsAlertTone.positive,
         title: title,
         onDismiss: onDismiss,
         semanticLabel: semanticLabel,
         actionLabel: actionLabel,
         onAction: onAction,
         key: key,
       );

  const DsInlineAlert.warning({
    required String message,
    String? title,
    VoidCallback? onDismiss,
    String? semanticLabel,
    String? actionLabel,
    VoidCallback? onAction,
    Key? key,
  }) : this._(
         message: message,
         tone: DsAlertTone.warning,
         title: title,
         onDismiss: onDismiss,
         semanticLabel: semanticLabel,
         actionLabel: actionLabel,
         onAction: onAction,
         key: key,
       );

  const DsInlineAlert.info({
    required String message,
    String? title,
    VoidCallback? onDismiss,
    String? semanticLabel,
    String? actionLabel,
    VoidCallback? onAction,
    Key? key,
  }) : this._(
         message: message,
         tone: DsAlertTone.info,
         title: title,
         onDismiss: onDismiss,
         semanticLabel: semanticLabel,
         actionLabel: actionLabel,
         onAction: onAction,
         key: key,
       );

  final DsAlertTone _tone;
  final String message;
  final String? title;
  final VoidCallback? onDismiss;
  final String? semanticLabel;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const double _glyphSize = 24;
  static const double _actionMaxShare = 0.45;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final colors = ds.color;

    final glyphSize = ds.space(_glyphSize);
    final closeTop = ds.space.sm + ds.space.xs2;
    final closeWidth = ds.space.md + glyphSize + ds.space.md;
    final closeHeight = closeTop + glyphSize + ds.space.sm;

    final (surface, glyph, closeColor) = switch (_tone) {
      DsAlertTone.negative => (
        colors.systemNegativeBackgroundPrimary,
        PhosphorIconsFill.info,
        colors.systemNegativeForegroundSecondary,
      ),
      DsAlertTone.positive => (
        colors.systemPositiveBackgroundPrimary,
        PhosphorIconsFill.checkCircle,
        colors.systemPositiveForegroundSecondary,
      ),
      DsAlertTone.warning => (
        colors.systemWarningBackgroundPrimary,
        PhosphorIconsFill.warning,
        colors.systemWarningForegroundSecondary,
      ),
      DsAlertTone.info => (
        colors.systemInfoBackgroundPrimary,
        PhosphorIconsFill.info,
        colors.systemInfoForegroundSecondary,
      ),
    };

    final content = colors.globalForegroundOnAccent;
    final heading = title;
    final action = actionLabel;
    final strings = DsStringsScope.of(context);
    final toneLabel = switch (_tone) {
      DsAlertTone.negative => strings.alertNegative,
      DsAlertTone.positive => strings.alertPositive,
      DsAlertTone.warning => strings.alertWarning,
      DsAlertTone.info => strings.alertInfo,
    };

    Widget row(double? actionMaxWidth) => Row(
      spacing: ds.space.sm,
      children: [
        DsPlainIcon(glyph, size: glyphSize, color: content, semanticLabel: toneLabel),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space.xs2,
            children: [
              if (heading != null) DsText.callout(heading, color: content),
              DsText.subheadline(message, color: content),
            ],
          ),
        ),
        if (action != null && actionMaxWidth != null)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: actionMaxWidth),
            child: DsButton.neutral(
              onPressed: onAction,
              label: action,
              size: DsButtonSize.md,
              isElevated: true,
              isDestructive: _tone == DsAlertTone.negative,
            ),
          ),
      ],
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        constraints: BoxConstraints(minHeight: onDismiss == null ? 0 : closeHeight),
        decoration: ShapeDecoration(
          color: surface,
          shadows: DsEffects.shadowDefault(colors.shadowDefault),
          shape: DsShape.adaptive(borderRadius: BorderRadius.circular(ds.radius.xl3)),
        ),
        child: Stack(
          children: [
            Semantics(
              container: true,
              liveRegion: true,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: ds.space.md,
                  end: onDismiss == null ? ds.space.md : closeWidth,
                  top: ds.space.sm,
                  bottom: ds.space.sm,
                ),
                child: action == null
                    ? row(null)
                    : LayoutBuilder(builder: (context, box) => row(box.maxWidth * _actionMaxShare)),
              ),
            ),
            if (onDismiss != null)
              PositionedDirectional(
                top: 0,
                end: 0,
                child: Semantics(
                  container: true,
                  button: true,
                  label: semanticLabel ?? strings.close,
                  child: DsPressable(
                    onPressed: onDismiss,
                    child: SizedBox(
                      width: closeWidth,
                      height: closeHeight,
                      child: Padding(
                        padding: EdgeInsets.only(top: closeTop),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: DsPlainIcon(
                            PhosphorIconsBold.x,
                            size: glyphSize,
                            color: closeColor,
                          ),
                        ),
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
