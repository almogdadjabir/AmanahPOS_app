import 'package:flutter/widgets.dart';

import '../generated/ds_palette.g.dart';
import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';

enum DsBeautifulIconTone { brand, info, positive, warning, negative, violet, mint, brown, teal }

enum DsBeautifulIconSize { md, lg }

class DsBeautifulIcon extends StatelessWidget {
  const DsBeautifulIcon(
    this.icon, {
    required this.tone,
    this.size = DsBeautifulIconSize.md,
    this.color,
    super.key,
  });

  final IconData icon;
  final DsBeautifulIconTone tone;
  final DsBeautifulIconSize size;
  final Color? color;

  static const double _baseSize = 48;
  static const double _shadowOffset = 4 / 3;
  static const double _shadowBlur = 8 / 3;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final dimension = ds.space(switch (size) {
      DsBeautifulIconSize.md => _baseSize,
      DsBeautifulIconSize.lg => 72,
    });
    final scale = dimension / _baseSize;

    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(dimension),
        painter: _BeautifulIconPainter(
          icon: icon,
          color:
              color ??
              switch (tone) {
                DsBeautifulIconTone.brand => ds.brand.brandForegroundPrimary,
                DsBeautifulIconTone.info => ds.color.systemInfoForegroundPrimary,
                DsBeautifulIconTone.positive => ds.color.systemPositiveForegroundPrimary,
                DsBeautifulIconTone.warning => ds.color.systemWarningForegroundPrimary,
                DsBeautifulIconTone.negative => ds.color.systemNegativeForegroundPrimary,
                DsBeautifulIconTone.violet => ds.color.accentVioletForegroundPrimary,
                DsBeautifulIconTone.mint => ds.color.accentMintForegroundPrimary,
                DsBeautifulIconTone.brown => ds.color.accentBrownForegroundPrimary,
                DsBeautifulIconTone.teal => ds.color.accentTealForegroundPrimary,
              },
          shadowColor: const Color(0x1F000000),
          textDirection: Directionality.of(context),
          hasHighlight: size == DsBeautifulIconSize.md,
          strokeWidth: scale,
          shadowOffset: _shadowOffset * scale,
          shadowBlur: _shadowBlur * scale,
        ),
      ),
    );
  }
}

class _BeautifulIconPainter extends CustomPainter {
  const _BeautifulIconPainter({
    required this.icon,
    required this.color,
    required this.shadowColor,
    required this.textDirection,
    required this.hasHighlight,
    required this.strokeWidth,
    required this.shadowOffset,
    required this.shadowBlur,
  });

  final IconData icon;
  final Color color;
  final Color shadowColor;
  final TextDirection textDirection;
  final bool hasHighlight;
  final double strokeWidth;
  final double shadowOffset;
  final double shadowBlur;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;

    _paintGlyph(
      canvas,
      size,
      TextStyle(
        color: color,
        shadows: [
          Shadow(
            color: shadowColor,
            offset: Offset(shadowOffset, shadowOffset),
            blurRadius: shadowBlur,
          ),
        ],
      ),
    );

    if (hasHighlight) {
      _paintGlyph(
        canvas,
        size,
        TextStyle(
          foreground: Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(
              center: Alignment.topLeft,
              radius: 1.1,
              colors: [
                DsPalette.baseWhite.withValues(alpha: DsOpacity.o30),
                DsPalette.baseWhite.withValues(alpha: DsOpacity.o0),
              ],
            ).createShader(bounds),
        ),
      );
    }

    _paintGlyph(
      canvas,
      size,
      TextStyle(
        foreground: Paint()
          ..blendMode = BlendMode.plus
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: const Alignment(0.5, 1),
            colors: [
              DsPalette.baseWhite.withValues(alpha: DsOpacity.o50),
              DsPalette.baseWhite.withValues(alpha: DsOpacity.o0),
            ],
          ).createShader(bounds),
      ),
    );
  }

  void _paintGlyph(Canvas canvas, Size size, TextStyle style) {
    final painter = TextPainter(
      textDirection: textDirection,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: style.copyWith(
          inherit: false,
          fontSize: size.height,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontFamilyFallback: icon.fontFamilyFallback,
          height: 1,
          leadingDistribution: TextLeadingDistribution.even,
        ),
      ),
    )..layout();

    painter.paint(
      canvas,
      Offset((size.width - painter.width) / 2, (size.height - painter.height) / 2),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(_BeautifulIconPainter oldDelegate) =>
      icon != oldDelegate.icon ||
      color != oldDelegate.color ||
      shadowColor != oldDelegate.shadowColor ||
      textDirection != oldDelegate.textDirection ||
      hasHighlight != oldDelegate.hasHighlight ||
      strokeWidth != oldDelegate.strokeWidth ||
      shadowOffset != oldDelegate.shadowOffset ||
      shadowBlur != oldDelegate.shadowBlur;
}
