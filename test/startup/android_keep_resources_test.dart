import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A release build removes Android resources nothing points to. A drawable that
/// only Dart names (as a string) must be listed in `res/raw/keep.xml`, or the
/// plugin that loads it throws on every release install.
void main() {
  test('every drawable Dart refers to by name survives a release build', () {
    final names = <String>{};
    final pattern = RegExp(
      r"(?:AndroidInitializationSettings\(|\bicon:)\s*'([a-z0-9_]+)'",
    );
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final match in pattern.allMatches(file.readAsStringSync())) {
        names.add(match.group(1)!);
      }
    }
    expect(names, contains('ic_notification'));

    final keepFile = File('android/app/src/main/res/raw/keep.xml');
    expect(keepFile.existsSync(), isTrue, reason: 'keep.xml is missing');
    final keep = keepFile.readAsStringSync();
    for (final name in names) {
      expect(keep, contains('@drawable/$name'));
    }
  });
}
