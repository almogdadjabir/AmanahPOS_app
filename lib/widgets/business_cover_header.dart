import 'dart:ui' as ui;

import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/widgets/business_avatar.dart';
import 'package:amana_pos/widgets/business_logo_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The business, as a contact card: its logo as a soft cover, and the whole
/// logo again in a circle that sits across the cover's lower edge.
///
/// [pull] is how far the page is dragged past its top (overscroll, in px).
/// The cover grows with the finger and the picture zooms a little, then both
/// spring back with the scroll, like the iOS stretchy header. The circle
/// stays glued to the cover's edge.
class BusinessCoverHeader extends StatelessWidget {
  const BusinessCoverHeader({
    super.key,
    required this.name,
    required this.logoUrl,
    this.subtitle,
    this.pull,
    this.coverHeight = 148,
    this.avatarSize = 96,
  });

  final String? name;
  final String? logoUrl;

  /// Under the name (who you are in this business).
  final String? subtitle;
  final ValueListenable<double>? pull;
  final double coverHeight;
  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final title = (name ?? '').trim();
    final sub = (subtitle ?? '').trim();
    final overlap = avatarSize / 2;

    Widget stack(double stretch) {
      final h = coverHeight + stretch;
      return SizedBox(
        height: h + overlap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: h,
              child: _Cover(
                logoUrl: logoUrl,
                zoom: 1 + stretch / (coverHeight * 2),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: h - overlap,
              child: Center(
                child: _Entrance(
                  child: BusinessAvatar(
                    name: name,
                    logoUrl: logoUrl,
                    size: avatarSize,
                    ring: 4,
                    shadow: true,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final p = pull;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        p == null
            ? stack(0)
            : ValueListenableBuilder<double>(
                valueListenable: p,
                builder: (_, v, _) => stack(v.clamp(0, 220)),
              ),
        const SizedBox(height: AppDims.s3),
        if (title.isNotEmpty)
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              height: 1.15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: colors.textPrimary,
            ),
          ),
        if (sub.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.3,
              color: colors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// The blurred logo. Behind it a solid tint, so a logo with transparent or
/// white areas still gives a cover with colour in it; over it a scrim that
/// settles into the page background at the bottom (the cover melts into the
/// page instead of ending on a hard edge).
class _Cover extends StatelessWidget {
  const _Cover({required this.logoUrl, required this.zoom});

  final String? logoUrl;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hasLogo = logoUrl != null && logoUrl!.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDims.rXl),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.primary.withValues(alpha: dark ? 0.55 : 0.85),
                  colors.primaryContainer,
                ],
              ),
            ),
          ),
          if (hasLogo)
            Transform.scale(
              scale: 1.5 * zoom,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: 28,
                  sigmaY: 28,
                  tileMode: TileMode.clamp,
                ),
                child: BusinessLogoImage(
                  url: logoUrl,
                  fit: BoxFit.cover,
                  fallback: (_) => const SizedBox.shrink(),
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: dark ? 0.28 : 0.04),
                  Colors.black.withValues(alpha: dark ? 0.46 : 0.20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The circle settles in once: a short spring from slightly small. Nothing
/// plays again on rebuilds, and "reduce motion" skips it.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (_, v, c) => Opacity(
        opacity: ((v - 0.9) / 0.1).clamp(0, 1),
        child: Transform.scale(scale: v, child: c),
      ),
      child: child,
    );
  }
}
