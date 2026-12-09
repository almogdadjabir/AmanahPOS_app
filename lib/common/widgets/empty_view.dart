import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

/// The one empty state: soft icon tile, calm copy, one action.
class AppEmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? ctaLabel;
  final VoidCallback? onCta;

  const AppEmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.ctaLabel,
    this.onCta,
  });

  @override
  Widget build(BuildContext context) {
    return DsEmptyView(
      icon: icon,
      title: title,
      message: subtitle,
      actionLabel: onCta != null ? ctaLabel : null,
      onAction: onCta,
    );
  }
}
