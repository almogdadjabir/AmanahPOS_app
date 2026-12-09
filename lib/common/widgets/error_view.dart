import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:flutter/widgets.dart';

/// The one error state: calm copy, one retry action.
class AppErrorView extends StatelessWidget {
  final String? message;
  final VoidCallback onRetry;
  final IconData icon;

  const AppErrorView({
    super.key,
    required this.onRetry,
    this.message,
    this.icon = PhosphorIconsRegular.cloudX,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return DsErrorView(
      title: tr.somethingWentWrong,
      message: message,
      retryLabel: tr.retry,
      onRetry: onRetry,
      icon: icon,
    );
  }
}
