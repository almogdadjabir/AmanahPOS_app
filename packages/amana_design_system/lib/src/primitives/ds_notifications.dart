import 'dart:math' as math;

import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import '../theme/ds_layers.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

enum DsNotificationDockView { horizontal, vertical, collapsed }

class DsNotification extends StatelessWidget {
  const DsNotification.notification({
    required this.message,
    this.tone,
    this.onTap,
    this.onExpand,
    this.actionLabel,
    this.onAction,
    this.countdown,
    super.key,
  }) : _isDock = false,
       title = null,
       description = null,
       primaryActionLabel = null,
       secondaryActionLabel = null,
       onPrimaryAction = null,
       onSecondaryAction = null,
       view = DsNotificationDockView.horizontal,
       onViewChanged = null;

  const DsNotification.dock({
    required this.title,
    required this.description,
    required this.primaryActionLabel,
    required this.secondaryActionLabel,
    this.view = DsNotificationDockView.horizontal,
    this.onPrimaryAction,
    this.onSecondaryAction,
    this.onViewChanged,
    super.key,
  }) : _isDock = true,
       tone = null,
       message = null,
       onTap = null,
       onExpand = null,
       actionLabel = null,
       onAction = null,
       countdown = null;

  final bool _isDock;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Animation<double>? countdown;

  final String? message;
  final DsAlertTone? tone;
  final VoidCallback? onTap;
  final VoidCallback? onExpand;
  final String? title;
  final String? description;
  final String? primaryActionLabel;
  final String? secondaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onSecondaryAction;
  final DsNotificationDockView view;
  final ValueChanged<DsNotificationDockView>? onViewChanged;

  @override
  Widget build(BuildContext context) {
    // Banners are shown from the root overlay, outside any Material; without
    // one their text gets Flutter's yellow "no style" underline.
    return Material(
      type: MaterialType.transparency,
      child: _isDock
          ? _buildDock(context)
          : _buildNotification(context, message: message!, onTap: onTap, onExpand: onExpand),
    );
  }

  Widget _buildNotification(
    BuildContext context, {
    required String message,
    VoidCallback? onTap,
    VoidCallback? onExpand,
  }) {
    final ds = context.ds;

    if (tone case final tone?) return _buildSystemAlert(context, tone, message: message);
    if (actionLabel case final label?) return _buildActionNotification(context, message, label);

    return Semantics(
      container: true,
      liveRegion: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          // Docked to the top edge, so it runs under the status bar.
          padding: EdgeInsets.fromLTRB(
            context.ds.space.xl3,
            MediaQuery.paddingOf(context).top + context.ds.space.xs,
            context.ds.space.xl3,
            context.ds.space.xs,
          ),
          alignment: Alignment.bottomCenter,
          decoration: ShapeDecoration(
            color: ds.brand.brandBackgroundPrimary,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(context.ds.radius.xl3),
                bottomRight: Radius.circular(context.ds.radius.xl3),
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DsPlainIcon(
                PhosphorIcons.smileyFill,
                size: context.ds.space.xl,
                color: ds.brand.brandBackgroundSecondary,
              ),
              DsGap.h(context.ds.space.sm),
              Expanded(child: DsText.headline(message, color: ds.color.globalForegroundOnAccent)),
              DsGap.h(context.ds.space.sm),
              Semantics(
                container: true,
                button: true,
                enabled: onExpand != null,
                label: DsStringsScope.of(context).expand,
                child: DsPressable(
                  onPressed: onExpand,
                  child: DsPlainIcon(
                    PhosphorIconsBold.caretDown,
                    size: context.ds.space.xl,
                    color: ds.color.globalForegroundOnAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionNotification(BuildContext context, String message, String label) {
    final ds = context.ds;
    final radius = BorderRadius.vertical(bottom: Radius.circular(ds.radius.xl3));
    return Semantics(
      container: true,
      liveRegion: true,
      child: DsClip(
        borderRadius: radius,
        child: ColoredBox(
          color: ds.brand.brandBackgroundPrimary,
          child: Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    ds.space.xl,
                    MediaQuery.paddingOf(context).top + ds.space.xs,
                    ds.space.md,
                    ds.space.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: DsText.headline(message, color: ds.color.globalForegroundOnAccent),
                      ),
                      DsGap.h(ds.space.sm),
                      DsButton.neutral(label: label, onPressed: onAction, size: DsButtonSize.md),
                    ],
                  ),
                ),
              ),
              if (countdown case final c?)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 3,
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      key: const ValueKey('ds-notification-countdown'),
                      animation: c,
                      builder: (context, _) => FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: c.value.clamp(0.0, 1.0),
                        child: ColoredBox(
                          color: ds.color.globalForegroundOnAccent.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSystemAlert(BuildContext context, DsAlertTone tone, {required String message}) {
    final ds = context.ds;
    final top = math.max(ds.space(72), MediaQuery.paddingOf(context).top + ds.space.xs);

    return Semantics(
      container: true,
      liveRegion: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(ds.space.xl, top, ds.space.xl, ds.space.md),
          decoration: ShapeDecoration(
            color: switch (tone) {
              DsAlertTone.negative => ds.color.systemNegativeBackgroundPrimary,
              DsAlertTone.positive => ds.color.systemPositiveBackgroundPrimary,
              DsAlertTone.warning => ds.color.systemWarningBackgroundPrimary,
              DsAlertTone.info => ds.color.systemInfoBackgroundPrimary,
            },
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(ds.radius.xl3)),
            ),
          ),
          child: DsText.headline(
            message,
            color: ds.color.globalForegroundOnAccent,
            align: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildDock(BuildContext context) {
    return _DsNotificationDock(
      title: title!,
      description: description!,
      primaryActionLabel: primaryActionLabel!,
      secondaryActionLabel: secondaryActionLabel!,
      view: view,
      onPrimaryAction: onPrimaryAction,
      onSecondaryAction: onSecondaryAction,
      onViewChanged: onViewChanged,
    );
  }
}

class _DsNotificationDock extends StatelessWidget {
  const _DsNotificationDock({
    required this.title,
    required this.description,
    required this.primaryActionLabel,
    required this.secondaryActionLabel,
    required this.view,
    this.onPrimaryAction,
    this.onSecondaryAction,
    this.onViewChanged,
  });

  final String title;
  final String description;
  final String primaryActionLabel;
  final String secondaryActionLabel;
  final DsNotificationDockView view;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onSecondaryAction;
  final ValueChanged<DsNotificationDockView>? onViewChanged;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final isCollapsed = view == DsNotificationDockView.collapsed;

    final dock = Container(
      width: isCollapsed ? 124 : double.infinity,
      padding: isCollapsed ? EdgeInsets.zero : EdgeInsets.all(context.ds.space.md),
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: isCollapsed ? Colors.transparent : ds.brand.brandBackgroundSecondary,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(context.ds.radius.xl3),
            bottomRight: Radius.circular(context.ds.radius.xl3),
          ),
        ),
      ),
      child: switch (view) {
        DsNotificationDockView.horizontal => _buildContent(context, _buildHorizontal(context)),
        DsNotificationDockView.vertical => _buildContent(context, _buildVertical(context)),
        DsNotificationDockView.collapsed => _buildCollapsed(context),
      },
    );

    return isCollapsed ? Center(child: dock) : dock;
  }

  Widget _buildContent(BuildContext context, Widget actions) {
    final ds = context.ds;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DsText.title3(title, color: ds.brand.brandForegroundPrimary, align: TextAlign.center),
        DsGap.v(context.ds.space.xs2),
        DsText.body(
          description,
          color: ds.color.globalForegroundSecondary,
          align: TextAlign.center,
        ),
        DsGap.v(context.ds.space.sm),
        actions,
      ],
    );
  }

  Widget _buildHorizontal(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: DsButton.secondary(label: secondaryActionLabel, onPressed: onSecondaryAction),
        ),
        DsGap.h(context.ds.space.md),
        Expanded(
          child: DsButton.primary(
            label: primaryActionLabel,
            onPressed: onPrimaryAction,
            isElevated: true,
          ),
        ),
      ],
    );
  }

  Widget _buildVertical(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DsButton.primary(label: primaryActionLabel, onPressed: onPrimaryAction, isElevated: true),
        DsGap.v(context.ds.space.xs),
        DsButton.secondary(label: secondaryActionLabel, onPressed: onSecondaryAction),
      ],
    );
  }

  Widget _buildCollapsed(BuildContext context) {
    final ds = context.ds;

    return Semantics(
      container: true,
      button: true,
      enabled: onViewChanged != null,
      expanded: false,
      label: DsStringsScope.of(context).expand,
      child: DsPressable(
        onPressed: onViewChanged == null
            ? null
            : () => onViewChanged!(DsNotificationDockView.horizontal),
        child: Container(
          height: 56,
          width: 124,
          decoration: ShapeDecoration(
            color: ds.color.globalForegroundOnAccent,
            shape: DsShape.adaptive(borderRadius: BorderRadius.circular(context.ds.radius.xl3)),
          ),
          child: DsPlainIcon(
            PhosphorIconsBold.caretUp,
            size: context.ds.space.xl,
            color: ds.color.globalForegroundPrimary,
          ),
        ),
      ),
    );
  }
}
