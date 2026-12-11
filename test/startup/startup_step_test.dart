import 'dart:async';

import 'package:amana_pos/utilities/startup_step.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a step that succeeds runs to the end', () async {
    var done = false;
    await startupStep('ok', () async => done = true);
    expect(done, isTrue);
  });

  test('a step that throws does not stop the app from starting', () async {
    await expectLater(
      startupStep('boom', () async => throw StateError('no icon')),
      completes,
    );
  });

  test('a step that never answers is given up on', () async {
    await expectLater(
      startupStep(
        'hang',
        () => Completer<void>().future,
        timeout: const Duration(milliseconds: 20),
      ),
      completes,
    );
  });
}
