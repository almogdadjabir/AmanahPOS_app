import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/utilities/extension.dart';
import 'package:amana_pos/widgets/business_logo_image.dart';
import 'package:flutter/material.dart';

/// The business as a circle: its whole logo (never cropped) on a clean
/// surface, or its initials when it has none. [ring] draws the border that
/// lets the circle sit on a cover picture.
class BusinessAvatar extends StatelessWidget {
  const BusinessAvatar({
    super.key,
    required this.name,
    required this.logoUrl,
    this.size = 40,
    this.ring = 0,
    this.shadow = false,
  });

  final String? name;
  final String? logoUrl;
  final double size;
  final double ring;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasLogo = logoUrl != null && logoUrl!.trim().isNotEmpty;
    final label = (name ?? '').trim();

    Widget initials(BuildContext _) => Center(
      child: Text(
        label.isEmpty ? '?' : label.initials,
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w600,
          color: colors.primary,
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surface,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: ColoredBox(
          color: hasLogo ? Colors.white : colors.primaryContainer,
          child: Padding(
            // A little air so a square logo is shown whole inside the circle.
            padding: EdgeInsets.all(hasLogo ? size * 0.12 : 0),
            child: BusinessLogoImage(url: logoUrl, fallback: initials),
          ),
        ),
      ),
    );
  }
}
