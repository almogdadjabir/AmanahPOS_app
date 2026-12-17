import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationButton extends StatelessWidget {
  const NotificationButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<NotificationBloc, NotificationState, int?>(
      selector: (s) => s.unreadCount,
      builder: (context, count) {
        final hasUnread = count != null && count > 0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            DsButton.neutral(
              onPressed: () => Navigator.pushNamed(
                context,
                RouteStrings.notificationsScreen,
              ),
              icon: PhosphorIconsRegular.bell,
              semanticLabel: context.tr.nfTitle,
              size: DsButtonSize.md,
              isElevated: true,
              minTouchTarget: true,
            ),
            if (hasUnread)
              PositionedDirectional(
                top: -context.ds.space.xs2,
                end: -context.ds.space.xs2,
                child: DsBadge.count(count, type: DsBadgeType.negative),
              ),
          ],
        );
      },
    );
  }
}
