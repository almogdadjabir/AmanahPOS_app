import 'dart:ui' as ui;

import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/widgets/backdrop_performance.dart';
import 'package:flutter/material.dart';

/// Lays [navBar] over [child] so the content scrolls underneath a graduated
/// blur instead of stopping at an opaque strip. Port of Baraka's DsNavBarOverlay.
///
/// Inside [child] `MediaQuery.padding.top` already includes the bar, so a scroll
/// view with no explicit padding clears it for free. Views that set their own
/// padding add [topInsetOf] (or read `MediaQuery.paddingOf(context).top`).
class AppNavBarOverlay extends StatelessWidget {
  /// Height of the 44px bars the screens already draw.
  static const double toolbarHeight = 44;

  /// Extra room under the bar so the fade has something to dissolve into.
  static const double _fadePad = 6;

  final Widget navBar;
  final Widget child;

  /// Set false for a bar that sits on a hero image and wants no wash at all.
  final bool blur;

  const AppNavBarOverlay({
    super.key,
    required this.navBar,
    required this.child,
    this.blur = true,
  });

  /// Status bar + bar + fade. Read inside [child].
  static double topInsetOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final status = mq.padding.top;
    final total = status + toolbarHeight + _fadePad;

    return Stack(
      children: [
        Positioned.fill(
          child: MediaQuery(
            data: mq.copyWith(
              padding: mq.padding.copyWith(top: total),
              viewPadding: mq.viewPadding.copyWith(top: total),
            ),
            child: child,
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AppNavBarBackdrop(
            blur: blur,
            child: Padding(
              padding: EdgeInsets.only(top: status, bottom: _fadePad),
              child: SizedBox(height: toolbarHeight, child: navBar),
            ),
          ),
        ),
      ],
    );
  }
}

/// Wraps a scroll view so its viewport starts below the nav bar while its
/// content still paints up underneath it.
///
/// The viewport edge sits under the bar, so pinned headers and the pull to
/// refresh control land where they should. The wrapped view MUST be given
/// `clipBehavior: Clip.none`, otherwise the content is cut at the viewport
/// edge and there is nothing left to blur.
class NavBarScrollInset extends StatelessWidget {
  final Widget child;

  const NavBarScrollInset({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: AppNavBarOverlay.topInsetOf(context)),
    // The inset is now real layout, so a view must not add it a second time.
    child: MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: child,
    ),
  );
}

/// The graduated blur + wash behind a nav bar. Also used directly as the
/// `flexibleSpace` of an [AppBar] that sits over its body.
class AppNavBarBackdrop extends StatelessWidget {
  final bool blur;
  final Widget child;

  const AppNavBarBackdrop({
    super.key,
    this.blur = true,
    this.child = const SizedBox.expand(),
  });

  static const double _sigma = 8;
  static const int _bands = 12;
  static const double _tintTop = 0.5;
  static const double _solidTop = 0.96;
  static const double _solidBottom = 0.9;

  @override
  Widget build(BuildContext context) {
    final bg = context.appColors.background;

    if (!blur) return _fade(bg, 0.01, 0);
    BackdropPerformance.ensureWatching();
    if (BackdropPerformance.degraded) return _fade(bg, _solidTop, _solidBottom);

    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            // Bands blur less toward the bottom edge, so the bar melts into the
            // content instead of ending on a line.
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
        _fade(bg, _tintTop, 0),
      ],
    );
  }

  Widget _fade(Color bg, double top, double bottom) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [bg.withValues(alpha: top), bg.withValues(alpha: bottom)],
      ),
    ),
    child: child,
  );
}
