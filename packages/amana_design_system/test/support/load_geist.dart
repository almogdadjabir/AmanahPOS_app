import 'dart:io';
import 'dart:ui' as ui;

import 'package:amana_design_system/amana_design_system.dart';

/// Loads the app's static Geist weights for tests that depend on real metrics
/// (goldens). Other tests keep the default test font so layout stays stable.
Future<void> loadGeist() async {
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final bytes = File('../../assets/fonts/Geist-$w.ttf').readAsBytesSync();
    await ui.loadFontFromList(bytes, fontFamily: DsFont.family);
  }
}
