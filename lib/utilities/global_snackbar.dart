import 'dart:async';
import 'dart:developer';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/utilities/utils.dart';
import 'package:flutter/widgets.dart';

/// A banner docked to the top edge that slides down. Rendering is the design
/// system's [DsNotification]; this class owns the overlay, timing and API.
class GlobalSnackBar {
  GlobalSnackBar._();

  static bool _isTest = false;
  static OverlayEntry? _entry;
  static Timer? _dismissTimer;

  static void enableTestMode() => _isTest = true;

  /// Hard cap so a persistent (error) toast can never brick the UI.
  static const Duration _autoDismissDuration = Duration(seconds: 3);
  static const Duration _persistentMaxDuration = Duration(seconds: 8);

  static void showSuccess({
    required String message,
    bool isAutoDismiss = true,
  }) => show(message: message, isAutoDismiss: isAutoDismiss);

  static void showError({required String message, bool isAutoDismiss = true}) =>
      show(message: message, isError: true, isAutoDismiss: isAutoDismiss);

  static void showWarning({
    required String message,
    bool isAutoDismiss = true,
  }) => show(message: message, isWarning: true, isAutoDismiss: isAutoDismiss);

  static void showInfo({required String message, bool isAutoDismiss = true}) =>
      show(message: message, isInfo: true, isAutoDismiss: isAutoDismiss);

  static void show({
    required String message,
    double? customTop,
    bool isError = false,
    bool isTop = false,
    bool isWarning = false,
    bool isInfo = false,
    bool isAutoDismiss = true,
    bool showIcon = true,
  }) {
    if (_isTest) return;

    Utils.hideKeyboard(Constants.navigatorKey.currentContext);

    final overlayState = Constants.navigatorKey.currentState?.overlay;
    if (overlayState == null || !overlayState.mounted) return;

    _hardRemove();

    final entry = OverlayEntry(
      builder: (context) => _SnackbarWidget(
        message: message,
        tone: isError
            ? DsAlertTone.negative
            : isWarning
            ? DsAlertTone.warning
            : isInfo
            ? DsAlertTone.info
            : DsAlertTone.positive,
        onDismissed: dismiss,
      ),
    );

    _entry = entry;

    try {
      overlayState.insert(entry);
    } catch (e) {
      log('Error inserting snackbar: $e');
      _entry = null;
      return;
    }

    final ttl = isAutoDismiss ? _autoDismissDuration : _persistentMaxDuration;
    _dismissTimer = Timer(ttl, _hardRemove);
  }

  static void dismiss() => _hardRemove();

  static void _hardRemove() {
    _dismissTimer?.cancel();
    _dismissTimer = null;

    final entry = _entry;
    _entry = null;
    if (entry == null) return;

    try {
      entry.remove();
    } catch (e) {
      log('Error removing snackbar: $e');
    }
  }
}

class _SnackbarWidget extends StatefulWidget {
  const _SnackbarWidget({
    required this.message,
    required this.tone,
    required this.onDismissed,
  });

  final String message;
  final DsAlertTone tone;
  final VoidCallback onDismissed;

  @override
  State<_SnackbarWidget> createState() => _SnackbarWidgetState();
}

class _SnackbarWidgetState extends State<_SnackbarWidget>
    with SingleTickerProviderStateMixin {
  static const Duration _enter = Duration(milliseconds: 300);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _enter,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: DsMotion.sheet,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      top: 0,
      start: 0,
      end: 0,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => FractionalTranslation(
          translation: Offset(0, _progress.value - 1),
          child: child,
        ),
        child: DsNotification.notification(
          message: widget.message,
          tone: widget.tone,
          onTap: widget.onDismissed,
        ),
      ),
    );
  }
}
