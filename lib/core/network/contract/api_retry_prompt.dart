import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:flutter/widgets.dart';

import 'api_error.dart';

/// Asks the user whether to retry a failed request. Used for every error the
/// contract calls retryable (`after` waits out `retry_after` on a countdown;
/// `backoff` and network failures retry at once). Concurrent failures share
/// one dialog. Shows the message and the support details line.
class ApiRetryPrompt {
  ApiRetryPrompt._();

  /// Tests (and headless runs) replace the UI with this.
  static Future<bool> Function(ApiError)? override;

  static Future<bool>? _showing;

  static Future<bool> ask(ApiError error) {
    final o = override;
    if (o != null) return o(error);
    return _showing ??= _show(error).whenComplete(() => _showing = null);
  }

  static Future<bool> _show(ApiError error) async {
    final context = Constants.navigatorKey.currentContext;
    if (context == null || !context.mounted) return false;
    final result = await showDsSheet<bool>(
      context,
      isDismissible: false,
      builder: (_) => _RetryDialog(error: error),
    );
    return result ?? false;
  }
}

class _RetryDialog extends StatefulWidget {
  const _RetryDialog({required this.error});
  final ApiError error;

  @override
  State<_RetryDialog> createState() => _RetryDialogState();
}

class _RetryDialogState extends State<_RetryDialog> {
  Timer? _timer;
  late int _left = widget.error.effectiveRetryAfter ?? 0;

  @override
  void initState() {
    super.initState();
    if (_left > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        setState(() => _left--);
        if (_left <= 0) t.cancel();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final e = widget.error;
    final details = e.detailsLine;
    // Server text online, catalog text offline, then the UI's own line.
    final message =
        e.displayMessage ??
        ApiError.fallbackResolver?.call(e) ??
        tr.somethingWentWrong;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.all(ds.space.md),
        child: DsAlertDialog(
          title: tr.somethingWentWrong,
          description: details == null
              ? message
              : '$message\n\n${tr.pcDetails}: $details',
          isCentered: true,
          actions: [
            DsButton.primary(
              label: _left > 0 ? '${tr.retry} ($_left)' : tr.retry,
              onPressed: _left > 0
                  ? null
                  : () => Navigator.of(context).pop(true),
            ),
            DsButton.neutral(
              label: tr.cancel,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}
