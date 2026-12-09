import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// The camera picture is the same in light and dark mode, so everything drawn
/// over it uses fixed black and white rather than themed surfaces.
const Color scannerBackground = DsPalette.gray975;
const Color scannerForeground = DsPalette.baseWhite;

/// Full-bleed camera with a viewfinder and one line of guidance.
class CameraScannerView extends StatelessWidget {
  const CameraScannerView({
    super.key,
    required this.controller,
    required this.onDetect,
    required this.detected,
  });

  final MobileScannerController controller;
  final void Function(BarcodeCapture capture) onDetect;

  /// A code was read: the viewfinder closes onto it before the screen leaves.
  final bool detected;

  static const double _widthFactor = 0.78;
  static const double _maxWidth = 340;
  static const double _aspect = 0.62;

  static Rect windowFor(Size size) {
    final width = math.min(size.width * _widthFactor, _maxWidth);
    return Rect.fromCenter(
      // A little above centre: the hint sits below and the phone is held low.
      center: Offset(size.width / 2, size.height * 0.44),
      width: width,
      height: width * _aspect,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final still = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final window = windowFor(constraints.biggest);

        return Stack(
          children: [
            Positioned.fill(
              child: MobileScanner(
                controller: controller,
                onDetect: onDetect,
                // Black until the first frame: no spinner for a wait this short.
                placeholderBuilder: (_) =>
                    const ColoredBox(color: scannerBackground),
                errorBuilder: (_, _) => const _CameraError(),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  // The brackets arrive from slightly outside and settle, and
                  // tighten once more on a read. A spring with no overshoot.
                  tween: Tween(begin: 1.12, end: detected ? 0.94 : 1),
                  duration: still
                      ? Duration.zero
                      : Duration(milliseconds: detected ? 220 : 450),
                  curve: DsMotion.sheet,
                  builder: (_, scale, _) => CustomPaint(
                    painter: _ViewfinderPainter(
                      window: window,
                      scale: still ? 1 : scale,
                      corner: ds.radius.xl3,
                      color: detected
                          ? ds.color.systemPositiveBackgroundPrimary
                          : scannerForeground,
                    ),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: ds.space.xl,
              end: ds.space.xl,
              top: window.bottom + ds.space.xl,
              child: Center(
                child: ScannerMaterial(
                  radius: ds.radius.full,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: ds.space.md,
                      vertical: ds.space.sm,
                    ),
                    child: DsText.subheadline(
                      context.tr.scanPlaceBarcodeHint,
                      align: TextAlign.center,
                      color: scannerForeground,
                      weight: 600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Translucent blurred surface for controls floating over the camera.
class ScannerMaterial extends StatelessWidget {
  const ScannerMaterial({
    super.key,
    required this.child,
    required this.radius,
    this.selected = false,
  });

  final Widget child;
  final double radius;
  final bool selected;

  static const double _sigma = 20;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: _sigma, sigmaY: _sigma),
        child: ColoredBox(
          color: selected
              ? scannerForeground
              : scannerBackground.withValues(alpha: DsOpacity.o40),
          child: child,
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return ColoredBox(
      color: scannerBackground,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(ds.space.xl),
          child: DsText.body(
            context.tr.somethingWentWrong,
            align: TextAlign.center,
            color: scannerForeground,
          ),
        ),
      ),
    );
  }
}

class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter({
    required this.window,
    required this.scale,
    required this.corner,
    required this.color,
  });

  final Rect window;
  final double scale;
  final double corner;
  final Color color;

  static const double _arm = 22;
  static const double _stroke = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: window.center,
      width: window.width * scale,
      height: window.height * scale,
    );

    // Everything but the window is dimmed, never hidden.
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(corner))),
      Paint()..color = scannerBackground.withValues(alpha: DsOpacity.o40),
    );

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;

    // One corner drawn once, then mirrored into the other three.
    final bracket = Path()
      ..moveTo(0, corner + _arm)
      ..lineTo(0, corner)
      ..arcToPoint(Offset(corner, 0), radius: Radius.circular(corner))
      ..lineTo(corner + _arm, 0);

    for (final (x, y) in const [
      (1.0, 1.0),
      (-1.0, 1.0),
      (1.0, -1.0),
      (-1.0, -1.0),
    ]) {
      canvas
        ..save()
        ..translate(
          x > 0 ? rect.left : rect.right,
          y > 0 ? rect.top : rect.bottom,
        )
        ..scale(x, y)
        ..drawPath(bracket, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ViewfinderPainter old) =>
      old.window != window ||
      old.scale != scale ||
      old.color != color ||
      old.corner != corner;
}
