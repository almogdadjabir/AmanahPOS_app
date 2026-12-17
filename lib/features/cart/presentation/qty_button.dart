import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

class QtyButton extends StatelessWidget {
  const QtyButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsPressable(
      onPressed: onTap,
      child: Opacity(
        opacity: onTap != null ? 1 : DsOpacity.o40,
        child: SizedBox(
          width: ds.space.touch(),
          height: ds.space.touch(),
          child: Center(
            child: DsIcon(
              icon,
              size: 16,
              color: ds.color.globalForegroundSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
