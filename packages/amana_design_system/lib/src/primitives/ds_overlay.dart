import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../generated/ds_primitives.g.dart';
import '../generated/ds_semantic.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_bottom_nav_backdrop.dart';
import 'ds_text.dart';

class DsOverlay extends StatelessWidget {
  const DsOverlay({
    required this.title,
    required this.child,
    this.leading,
    this.trailing,
    this.search,
    this.actions = const <Widget>[],
    this.heading,
    this.subtitle,
    this.showDragHandle = true,
    this.padIncludesSafeArea = false,
    this.background,
    this.padBottom,
    this.hideTitle = false,
    this.gap,
    this.fadeTop = false,
    this.blurActions = false,
    super.key,
  });

  final String title;
  final Widget child;
  final Widget? leading;
  final Widget? trailing;
  final Widget? heading;

  /// One quiet line under the title.
  final String? subtitle;
  final Widget? search;
  final List<Widget> actions;
  final bool showDragHandle;
  final bool padIncludesSafeArea;
  final Color? background;
  final double? padBottom;
  final bool hideTitle;
  final double? gap;

  /// Softens the top edge of a scrolling [child], so rows fade out under the
  /// header instead of being cut by a hard line.
  final bool fadeTop;

  /// Floats [actions] on the bottom bar's blur with [child] scrolling under
  /// them, instead of a solid strip below. [child] reads the dock's height as
  /// `MediaQuery.paddingOf(context).bottom` and must add it after its last
  /// row (the same contract as [DsDockLayout]).
  final bool blurActions;

  static const double _toolbarHeight = 44;
  static const double _handleWidth = 36;
  static const double _handleHeight = 5;
  static const double _fadeHeight = DsSpace.sm;
  static const double _titleInset = DsSpace.md + _toolbarHeight + DsSpace.md;

  @override
  Widget build(BuildContext context) {
    final colors = context.ds.color;
    final mq = MediaQuery.of(context);
    final pad = padBottom ?? context.ds.space.xl4;
    final safe = mq.padding.bottom;
    final bottomPad =
        (padIncludesSafeArea ? math.max(pad, safe) : pad + safe) + mq.viewInsets.bottom;

    if (blurActions && actions.isNotEmpty) {
      return Semantics(
        container: true,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: background ?? colors.globalBackgroundElevated,
            shape: DsShape.top(context.ds.radius.xl3),
          ),
          child: _BlurDocked(
            // The dock carries the keyboard and home-indicator room itself.
            bottomPad:
                (padIncludesSafeArea ? math.max(pad, safe) : pad + safe) + mq.viewInsets.bottom,
            actions: actions,
            spacing: context.ds.space.xs,
            body: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: gap ?? context.ds.space.md,
              children: [
                _header(context, colors),
                if (search != null) _inset(search!),
                Flexible(
                  child: fadeTop
                      ? _faded(child, background ?? colors.globalBackgroundElevated)
                      : child,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: background ?? colors.globalBackgroundElevated,
          shape: DsShape.top(context.ds.radius.xl3),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomPad),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: gap ?? context.ds.space.md,
            children: [
              _header(context, colors),
              if (search != null) _inset(search!),
              Flexible(
                child: fadeTop
                    ? _faded(child, background ?? colors.globalBackgroundElevated)
                    : child,
              ),
              if (actions.isNotEmpty)
                _inset(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    spacing: context.ds.space.xs,
                    children: actions,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _faded(Widget child, Color color) => Stack(
    children: [
      child,
      PositionedDirectional(
        top: 0,
        start: 0,
        end: 0,
        height: _fadeHeight,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color, color.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: DsSpace.md),
    child: child,
  );

  Widget _header(BuildContext context, DsColors colors) => Padding(
    padding: EdgeInsets.only(bottom: gap == null ? DsSpace.xs : 0),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: gap != null && showDragHandle ? gap! : 0,
      children: [
        if (showDragHandle)
          Padding(
            padding: const EdgeInsets.only(top: DsSpace.xs),
            child: Container(
              width: _handleWidth,
              height: _handleHeight,
              decoration: ShapeDecoration(
                color: colors.globalForegroundDisabled,
                shape: StadiumBorder(),
              ),
            ),
          ),
        if (heading != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DsSpace.xl),
            child: Semantics(
              header: true,
              headingLevel: 2,
              label: title,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DsSpace.xs,
                children: [
                  ?leading,
                  Expanded(child: ExcludeSemantics(child: heading!)),
                  ?trailing,
                ],
              ),
            ),
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: gap == null ? _toolbarHeight : context.ds.space(_toolbarHeight),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: leading == null && trailing == null ? DsSpace.md : _titleInset,
                  ),
                  child: Center(
                    child: hideTitle
                        ? Semantics(
                            header: true,
                            headingLevel: 2,
                            label: title,
                            child: const SizedBox.shrink(),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Semantics(
                                header: true,
                                headingLevel: 2,
                                child: DsText.title3(title, align: TextAlign.center),
                              ),
                              if (subtitle != null)
                                DsText.footnote(
                                  subtitle!,
                                  align: TextAlign.center,
                                  color: colors.globalForegroundSecondary,
                                ),
                            ],
                          ),
                  ),
                ),
                if (leading != null)
                  PositionedDirectional(
                    start: DsSpace.md,
                    top: 0,
                    bottom: 0,
                    child: Center(child: leading!),
                  ),
                if (trailing != null)
                  PositionedDirectional(
                    end: DsSpace.md,
                    top: 0,
                    bottom: 0,
                    child: Center(child: trailing!),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// [body] with [actions] floating over its bottom edge on the bottom bar's
/// blur. The dock's measured height reaches [body] as bottom padding.
class _BlurDocked extends StatefulWidget {
  const _BlurDocked({
    required this.body,
    required this.actions,
    required this.bottomPad,
    required this.spacing,
  });

  final Widget body;
  final List<Widget> actions;
  final double bottomPad;
  final double spacing;

  @override
  State<_BlurDocked> createState() => _BlurDockedState();
}

class _BlurDockedState extends State<_BlurDocked> {
  static const double _buttonHeight = 56;

  final _dockKey = GlobalKey();
  double? _measured;

  double get _guess =>
      DsSpace.sm +
      _buttonHeight * widget.actions.length +
      widget.spacing * (widget.actions.length - 1) +
      widget.bottomPad;

  void _measure() {
    final box = _dockKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !mounted) return;
    if (_measured == null || (box.size.height - _measured!).abs() > 0.5) {
      setState(() => _measured = box.size.height);
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final mq = MediaQuery.of(context);
    final dock = _measured ?? _guess;

    return Stack(
      children: [
        MediaQuery(
          data: mq.copyWith(padding: mq.padding.copyWith(bottom: dock)),
          child: widget.body,
        ),
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: 0,
          child: KeyedSubtree(
            key: _dockKey,
            child: DsBottomNavBackdrop(
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  DsSpace.md,
                  DsSpace.sm,
                  DsSpace.md,
                  widget.bottomPad,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: widget.spacing,
                  children: widget.actions,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
