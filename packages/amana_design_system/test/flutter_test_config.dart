import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  DsBackdropPerformance.debugDrawBlur = true;
  await testMain();
}
