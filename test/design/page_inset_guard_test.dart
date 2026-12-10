import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // A screen builds its DsPage, so its own context sits above the page's bar:
  // MediaQuery's top inset there is the status bar only and content hides
  // under the bar. DsPage.contentTop is right from any context.
  test('screens with a DsPage read the top inset from the page', () {
    final offenders = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          if (f.readAsStringSync() case final source
              when (source.contains('DsPage.pushed(') ||
                      source.contains('DsPage.tab(')) &&
                  RegExp(
                    r'MediaQuery\s*\.\s*(paddingOf\(\s*context\s*\)|of\(\s*context\s*\)\s*\.\s*padding)\s*\.\s*top',
                  ).hasMatch(source))
            f.path,
    ];
    expect(offenders, isEmpty);
  });
}
