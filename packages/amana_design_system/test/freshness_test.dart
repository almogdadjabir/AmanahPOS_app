import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The parity guarantee: committed token code must equal what the generator
/// produces from the committed Figma export. A hand-edited .g.dart or a stale
/// regeneration fails here.
void main() {
  test('generated token code is current', () {
    final result = Process.runSync('dart', [
      'run',
      'tool/ds_token_gen/bin/generate.dart',
      '--check',
    ], workingDirectory: Directory.current.parent.parent.path);
    expect(
      result.exitCode,
      0,
      reason:
          '${result.stdout}\n${result.stderr}\n'
          'Run: dart run tool/ds_token_gen/bin/generate.dart',
    );
  });
}
