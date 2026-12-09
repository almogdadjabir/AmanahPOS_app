import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/barcode_scanner/presentation/bloc/barcode_scanner_bloc.dart';
import 'package:amana_pos/barcode_scanner/presentation/widgets/camera_scanner_view.dart';
import 'package:amana_pos/barcode_scanner/presentation/widgets/permission_view.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller;

  String? _lastCode;
  DateTime? _lastScanAt;

  static const Duration _scanThrottle = Duration(milliseconds: 900);

  /// Long enough to see what was read, short enough not to feel like a wait.
  static const Duration _confirm = Duration(milliseconds: 250);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upcA,
        BarcodeFormat.upcE,
        BarcodeFormat.code128,
        BarcodeFormat.code39,
        BarcodeFormat.code93,
        BarcodeFormat.itf,
        BarcodeFormat.qrCode,
      ],
    );

    context.read<BarcodeScannerBloc>().add(const BarcodeScannerStarted());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bloc = context.read<BarcodeScannerBloc>();
    // The system permission prompt also makes the app inactive, and there is
    // no camera to stop or start while it is up.
    final hasCamera = bloc.state.hasCameraPermission;

    if (state == AppLifecycleState.resumed) {
      bloc.add(const BarcodeScannerPermissionRefreshed());
      if (hasCamera) unawaited(_camera(_controller.start));
      return;
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      bloc.add(const BarcodeScannerPaused());
      if (hasCamera) unawaited(_camera(_controller.stop));
    }
  }

  /// A camera that is still starting refuses a second start; that is fine.
  Future<void> _camera(Future<void> Function() action) async {
    try {
      await action();
    } on MobileScannerException catch (_) {}
  }

  bool _shouldAcceptCode(String code) {
    final now = DateTime.now();

    if (_lastCode == code &&
        _lastScanAt != null &&
        now.difference(_lastScanAt!) < _scanThrottle) {
      return false;
    }

    _lastCode = code;
    _lastScanAt = now;
    return true;
  }

  void _onDetect(BarcodeCapture capture) {
    final code = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .firstOrNull;

    if (code == null) return;
    if (!_shouldAcceptCode(code)) return;

    context.read<BarcodeScannerBloc>().add(BarcodeScannerCodeDetected(code));
  }

  Future<void> _finish(String code) async {
    unawaited(HapticFeedback.mediumImpact());
    await Future<void>.delayed(_confirm);
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DsScreen(
        child: ColoredBox(
          color: scannerBackground,
          child: BlocConsumer<BarcodeScannerBloc, BarcodeScannerState>(
            listenWhen: (previous, current) =>
                previous.scannedCode != current.scannedCode &&
                current.scannedCode != null,
            listener: (context, state) => _finish(state.scannedCode!),
            builder: (context, state) {
              final hasCamera = state.hasCameraPermission;

              return Stack(
                children: [
                  Positioned.fill(child: _body(state)),
                  PositionedDirectional(
                    top: MediaQuery.paddingOf(context).top + ds.space.sm,
                    start: ds.space.md,
                    end: ds.space.md,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _RoundControl(
                          icon: PhosphorIconsRegular.x,
                          label: context.tr.close,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        if (hasCamera)
                          ValueListenableBuilder<MobileScannerState>(
                            valueListenable: _controller,
                            builder: (context, camera, _) => _RoundControl(
                              icon: PhosphorIconsRegular.lightning,
                              label: context.tr.scanTorch,
                              selected: camera.torchState == TorchState.on,
                              onPressed: () =>
                                  unawaited(_camera(_controller.toggleTorch)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _body(BarcodeScannerState state) {
    final tr = context.tr;
    final bloc = context.read<BarcodeScannerBloc>();
    void openSettings() =>
        bloc.add(const BarcodeScannerOpenSettingsRequested());

    switch (state.status) {
      case BarcodeScannerStatus.initial:
      case BarcodeScannerStatus.checkingPermission:
        // Plain black behind the system's own permission prompt.
        return const SizedBox.expand();

      case BarcodeScannerStatus.permissionDenied:
        return PermissionView(
          title: tr.scanPermissionNeededTitle,
          message: tr.scanPermissionNeededMessage,
          buttonText: tr.scanAllowCamera,
          onPressed: () => bloc.add(const BarcodeScannerPermissionRequested()),
        );

      case BarcodeScannerStatus.permissionPermanentlyDenied:
        return PermissionView(
          title: tr.scanPermissionDisabledTitle,
          message: tr.scanPermissionDisabledMessage,
          buttonText: tr.prnOpenSettings,
          onPressed: openSettings,
        );

      case BarcodeScannerStatus.permissionRestricted:
        return PermissionView(
          title: tr.scanRestrictedTitle,
          message: tr.scanRestrictedMessage,
          buttonText: tr.prnOpenSettings,
          onPressed: openSettings,
        );

      case BarcodeScannerStatus.permissionGranted:
      case BarcodeScannerStatus.scanning:
      case BarcodeScannerStatus.detected:
      case BarcodeScannerStatus.failure:
        return CameraScannerView(
          controller: _controller,
          onDetect: _onDetect,
          detected: state.status == BarcodeScannerStatus.detected,
        );
    }
  }
}

class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool selected;

  static const double _size = 44;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Semantics(
      button: true,
      toggled: selected ? true : null,
      label: label,
      child: DsPressable(
        onPressed: onPressed,
        pressesOnPointerDown: true,
        child: ScannerMaterial(
          radius: ds.radius.full,
          selected: selected,
          child: SizedBox.square(
            dimension: ds.space(_size),
            child: Center(
              child: DsIcon(
                icon,
                size: 20,
                color: selected ? scannerBackground : scannerForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
