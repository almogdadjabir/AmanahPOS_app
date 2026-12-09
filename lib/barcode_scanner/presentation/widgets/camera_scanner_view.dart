import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/barcode_scanner/presentation/widgets/scan_line.dart';
import 'package:amana_pos/barcode_scanner/presentation/widgets/scanner_overlay_painter.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class CameraScannerView extends StatelessWidget {
  final MobileScannerController controller;
  final Animation<double> scanLineAnimation;
  final void Function(BarcodeCapture capture) onDetect;

  const CameraScannerView({
    super.key,
    required this.controller,
    required this.scanLineAnimation,
    required this.onDetect,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        Positioned.fill(
          child: MobileScanner(
            controller: controller,
            onDetect: onDetect,
            fit: BoxFit.cover,
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: ScannerOverlayPainter(
              scrim: ds.color.overlayScrim,
              border: ds.color.globalForegroundOnAccent.withValues(
                alpha: DsOpacity.o20,
              ),
              accent: ds.color.systemPositiveBackgroundPrimary,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        ScanLine(animation: scanLineAnimation),
        PositionedDirectional(
          start: ds.space.xl,
          end: ds.space.xl,
          bottom: bottomPadding + ds.space.xl4,
          child: _instruction(context, ds),
        ),
      ],
    );
  }

  Widget _instruction(BuildContext context, DsTokens ds) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ds.color.overlayScrim,
        borderRadius: BorderRadius.circular(ds.radius.lg),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: ds.space.md,
          vertical: ds.space.sm,
        ),
        child: DsText.callout(
          context.tr.scanPlaceBarcodeHint,
          align: TextAlign.center,
          color: ds.color.globalForegroundOnAccent,
        ),
      ),
    );
  }
}
