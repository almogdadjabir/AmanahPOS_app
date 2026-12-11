// The user-visible app name: "AmanaPOS", and "أمانة" in Arabic. The package
// id (amana_pos / com.amanapos) is internal and must never reach the screen.
import 'dart:io';

import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  const res = 'android/app/src/main/res';

  test('Android launcher label is localized', () {
    expect(
      _read('android/app/src/main/AndroidManifest.xml'),
      contains('android:label="@string/app_name"'),
    );
    expect(
      _read('$res/values/strings.xml'),
      contains('<string name="app_name">AmanaPOS</string>'),
    );
    expect(
      _read('$res/values-ar/strings.xml'),
      contains('<string name="app_name">أمانة</string>'),
    );
  });

  test('iOS home screen name is localized', () {
    final plist = _read('ios/Runner/Info.plist');
    for (final key in ['CFBundleDisplayName', 'CFBundleName']) {
      expect(
        plist,
        matches(RegExp('<key>$key</key>\\s*<string>AmanaPOS</string>')),
        reason: key,
      );
    }
    expect(
      _read('ios/Runner/ar.lproj/InfoPlist.strings'),
      contains('"CFBundleDisplayName" = "أمانة";'),
    );
    // A .strings file that Xcode does not know about never ships.
    final project = _read('ios/Runner.xcodeproj/project.pbxproj');
    expect(project, contains('path = ar.lproj/InfoPlist.strings;'));
    expect(project, contains('InfoPlist.strings in Resources'));
    expect(project, matches(RegExp(r'knownRegions = \([^)]*\bar,')));
  });

  test('web title and manifest use the brand name', () {
    expect(_read('web/index.html'), contains('<title>AmanaPOS</title>'));
    expect(_read('web/index.html'), isNot(contains('content="amana_pos"')));
    expect(_read('web/manifest.json'), isNot(contains('amana_pos')));
  });

  test('in-app title follows the app language', () {
    expect(lookupAppLocalizations(const Locale('en')).appName, 'AmanaPOS');
    expect(lookupAppLocalizations(const Locale('ar')).appName, 'أمانة');
    expect(_read('lib/app.dart'), contains('onGenerateTitle:'));
  });
}
