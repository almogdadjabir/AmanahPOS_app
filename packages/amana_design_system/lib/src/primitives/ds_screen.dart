import 'package:flutter/material.dart';

import '../theme/ds_context.dart';
import 'ds_dock.dart';

/// A bare full-screen page: background only, no navigation bar. For screens
/// that own the whole display (splash, passcode, onboarding) where [DsPage]'s
/// bar would be wrong. Content handles its own safe area.
class DsScreen extends StatelessWidget {
  const DsScreen({required this.child, this.dock, this.resizeToAvoidBottomInset = true, super.key});

  final Widget child;

  /// Floats over the content on a blur; see [DsDockLayout].
  final Widget? dock;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final dock = this.dock;

    return Scaffold(
      backgroundColor: context.ds.color.globalBackgroundBase,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: dock == null ? child : DsDockLayout(body: child, dock: dock),
    );
  }
}
