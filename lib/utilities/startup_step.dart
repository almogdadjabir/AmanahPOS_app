import 'dart:async';

import 'package:flutter/foundation.dart';

/// Runs one optional start-up step so it can never keep the app on the splash:
/// a failure is reported and skipped, and a step that never answers is given up
/// on after [timeout].
Future<void> startupStep(
  String name,
  Future<void> Function() run, {
  Duration timeout = const Duration(seconds: 8),
}) async {
  try {
    await run().timeout(timeout);
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'startup',
        context: ErrorDescription('while running the "$name" step'),
      ),
    );
  }
}
