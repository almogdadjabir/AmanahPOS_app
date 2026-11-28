import 'package:amana_pos/utilities/global_snackbar.dart';

import 'api_error.dart';

/// THE way a screen tells the user a call failed. Shows [ApiError.userMessage]
/// (server text online, cached catalog offline) as an error toast: never a
/// raw exception, status code or error code.
void showApiError(ApiError error) =>
    GlobalSnackBar.showError(message: error.userMessage);

/// Same for screens that only hold the `String?` a repository / bloc state
/// carries (`Left(message)` of RequestHandler). A null or blank message
/// becomes the localised generic line; a null message from a cancelled call
/// is the caller's cue to show nothing, so check that before calling.
void showFailure(String? message) {
  final text = message?.trim();
  GlobalSnackBar.showError(
    message: (text == null || text.isEmpty)
        ? const ApiError().userMessage
        : text,
  );
}

/// Whole seconds left of [error]'s `retry_after`, one tick per second down
/// to 0 (emits the starting value first). Empty when the error has no wait.
/// Drive a disabled "Retry (12)" button from it.
Stream<int> retryCountdown(ApiError error) async* {
  var left = error.effectiveRetryAfter ?? 0;
  if (left <= 0) return;
  yield left;
  while (left > 0) {
    await Future<void>.delayed(const Duration(seconds: 1));
    yield --left;
  }
}
