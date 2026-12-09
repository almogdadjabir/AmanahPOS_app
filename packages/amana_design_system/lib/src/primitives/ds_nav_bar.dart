import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_semantic.g.dart';
import '../theme/ds_context.dart';
import 'ds_backdrop_perf.dart';
import 'ds_button.dart';
import 'ds_text.dart';

class DsNavBar extends StatelessWidget {
  const DsNavBar({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.blur = true,
    this.showTitle = true,
    this.wrapTitle = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool blur;
  final bool showTitle;
  final bool wrapTitle;

  static const Duration _titleFade = Duration(milliseconds: 200);

  static const double toolbarHeight = 44;
  static const double _bottomPad = 8;
  static const double _gutter = 60;

  static double heightOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + context.dp(toolbarHeight + _bottomPad);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final topInset = MediaQuery.paddingOf(context).top;
    final gutter = ds.space(_gutter);

    final bar = Padding(
      padding: EdgeInsets.only(top: topInset, bottom: ds.space(_bottomPad)),
      child: ConstrainedBox(
        constraints: wrapTitle
            ? BoxConstraints(minHeight: ds.space(toolbarHeight))
            : BoxConstraints.tightFor(height: ds.space(toolbarHeight)),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: ds.space.md),
          child: Stack(
            alignment: Alignment.center,
            children: [
              ExcludeSemantics(
                excluding: !showTitle,
                child: AnimatedSlide(
                  offset: showTitle ? Offset.zero : const Offset(0, 0.25),
                  duration: _titleFade,
                  curve: Curves.easeOut,
                  child: AnimatedOpacity(
                    opacity: showTitle ? 1 : 0,
                    duration: _titleFade,
                    curve: Curves.easeOut,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: gutter),
                      child: Semantics(
                        sortKey: const OrdinalSortKey(0),
                        header: true,
                        headingLevel: 1,
                        namesRoute: defaultTargetPlatform != TargetPlatform.iOS,
                        child: _titleBlock(context),
                      ),
                    ),
                  ),
                ),
              ),
              if (leading != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    container: true,
                    sortKey: const OrdinalSortKey(1),
                    child: leading,
                  ),
                ),
              if (trailing != null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Semantics(
                    container: true,
                    sortKey: const OrdinalSortKey(2),
                    child: trailing,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: _NavBarBackdrop(blur: blur, child: bar),
    );
  }

  Widget _titleBlock(BuildContext context) {
    final ds = context.ds;
    final heading = DsText.title3(
      title,
      maxLines: wrapTitle ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      align: TextAlign.center,
    );
    final block = subtitle == null
        ? heading
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              heading,
              DsText.subheadline(
                subtitle!,
                color: ds.color.globalForegroundSecondary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                align: TextAlign.center,
              ),
            ],
          );

    if (wrapTitle) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: ds.space.xs),
        child: block,
      );
    }
    return subtitle == null ? block : OverflowBox(maxHeight: double.infinity, child: block);
  }
}

class DsNavBarOverlay extends StatelessWidget {
  const DsNavBarOverlay({required this.navBar, required this.child, super.key});

  final Widget navBar;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final top = DsNavBar.heightOf(context);

    // Painted last so it sits on top, but read first.
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            sortKey: const OrdinalSortKey(1),
            child: MediaQuery(
              data: mq.copyWith(
                padding: mq.padding.copyWith(top: top),
                viewPadding: mq.viewPadding.copyWith(top: top),
              ),
              child: child,
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Semantics(sortKey: const OrdinalSortKey(0), child: navBar),
        ),
      ],
    );
  }
}

class DsBackButton extends StatelessWidget {
  const DsBackButton({
    required this.onPressed,
    this.semanticLabel,
    this.size = DsButtonSize.md,
    super.key,
  });

  static const IconData glyph = PhosphorIconsBold.caretLeft;

  final VoidCallback? onPressed;
  final String? semanticLabel;
  final DsButtonSize size;

  @override
  Widget build(BuildContext context) => DsButton.neutral(
    onPressed: onPressed,
    icon: Directionality.of(context) == TextDirection.rtl ? PhosphorIconsBold.caretRight : glyph,
    semanticLabel:
        semanticLabel ??
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        )?.backButtonTooltip ??
        'Back',
    size: size,
    isElevated: true,
  );
}

class _NavBarBackdrop extends StatelessWidget {
  const _NavBarBackdrop({required this.blur, required this.child});

  final bool blur;
  final Widget child;

  static const double _sigma = 8;
  static const int _bands = 12;

  static const double _tintTop = 0.5;
  static const double _solidTop = 0.96;
  static const double _solidBottom = 0.9;

  @override
  Widget build(BuildContext context) {
    final c = context.ds.color;

    if (!blur) return _fade(c, 0.01, 0, child);
    DsBackdropPerformance.ensureWatching();
    if (DsBackdropPerformance.degraded) return _fade(c, _solidTop, _solidBottom, child);

    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: BackdropGroup(
              child: Column(
                children: [
                  for (var band = 0; band < _bands; band++)
                    Expanded(
                      child: ClipRect(
                        child: BackdropFilter.grouped(
                          filter: ui.ImageFilter.blur(
                            sigmaX: _sigma * (_bands - band - 0.5) / _bands,
                            sigmaY: _sigma * (_bands - band - 0.5) / _bands,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        _fade(c, _tintTop, 0, child),
      ],
    );
  }

  Widget _fade(DsColors c, double top, double bottom, Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          c.globalBackgroundBase.withValues(alpha: top),
          c.globalBackgroundBase.withValues(alpha: bottom),
        ],
      ),
    ),
    child: child,
  );
}
