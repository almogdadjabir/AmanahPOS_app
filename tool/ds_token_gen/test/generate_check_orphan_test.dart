// tool/ds_token_gen/test/generate_check_orphan_test.dart
import 'dart:io';

import 'package:test/test.dart';

/// `--check` must fail if the output directory holds a .dart file the
/// generator no longer produces, not just when a produced file's contents
/// are stale. Runs the real CLI as a subprocess against the real output
/// directory, but cleans up the planted file in a `finally` so the tree is
/// left exactly as found.
void main() {
  test('--check fails and names an orphan .g.dart file, and recovers once removed', () {
    const repoRoot = '../..';
    const outDir = 'packages/amana_design_system/lib/src/generated';
    final orphan = File('$repoRoot/$outDir/ds_orphan_test_only.g.dart');

    ProcessResult runCheck() => Process.runSync('dart', [
      'run',
      'tool/ds_token_gen/bin/generate.dart',
      '--check',
    ], workingDirectory: repoRoot);

    // Sanity: the real, committed tree passes before this test touches it.
    final before = runCheck();
    expect(before.exitCode, 0, reason: '${before.stdout}\n${before.stderr}');

    expect(orphan.existsSync(), isFalse, reason: 'a previous run left this fixture behind');
    orphan.writeAsStringSync('// not produced by the generator; test fixture only\n');

    try {
      final result = runCheck();
      expect(result.exitCode, isNot(0));
      expect('${result.stdout}${result.stderr}', contains('ds_orphan_test_only.g.dart'));
    } finally {
      if (orphan.existsSync()) orphan.deleteSync();
    }

    final after = runCheck();
    expect(after.exitCode, 0, reason: '${after.stdout}\n${after.stderr}');
  });
}
