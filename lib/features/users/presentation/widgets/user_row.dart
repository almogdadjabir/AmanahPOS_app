import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/features/users/data/models/responses/user_response_dto.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/features/users/presentation/user_detail_screen.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_actions.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void openUserDetail(BuildContext context, UserData user) {
  final bloc = context.read<UserBloc>();
  Navigator.of(context).push(
    motionPageRoute(
      BlocProvider.value(
        value: bloc,
        child: UserDetailScreen(user: user),
      ),
    ),
  );
}

/// Grouped list of team members under a section header. Swipe reveals
/// Deactivate (Reactivate for inactive members).
class UserListGroup extends StatelessWidget {
  final String title;
  final List<UserData> users;

  const UserListGroup({super.key, required this.title, required this.users});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return DsList(
      header: DsListHeader(title: title),
      hasBackground: true,
      hasDivider: true,
      spacing: DsSpace.zero,
      children: [
        for (var i = 0; i < users.length; i++)
          if (!canEditTeamMember(context, users[i]))
            UserRow(key: ValueKey(users[i].id ?? i), user: users[i])
          else
            DsSwipeActions(
              actions: [
                if (users[i].isActiveUser)
                  DsSwipeAction(
                    label: tr.tmSwipeDeactivate,
                    icon: PhosphorIconsRegular.prohibit,
                    tone: DsSwipeTone.negative,
                    onPressed: () => confirmDeactivateUser(context, users[i]),
                  )
                else
                  DsSwipeAction(
                    label: tr.cuReactivate,
                    icon: PhosphorIconsRegular.userCheck,
                    tone: DsSwipeTone.brand,
                    onPressed: () => reactivateUser(context, users[i]),
                  ),
              ],
              child: UserRow(key: ValueKey(users[i].id ?? i), user: users[i]),
            ),
      ],
    );
  }
}

/// Round avatar with initials. Managers get the violet tint, inactive members
/// are dimmed.
class UserAvatar extends StatelessWidget {
  final UserData user;
  final bool isHero;

  const UserAvatar({super.key, required this.user, this.isHero = false});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final active = user.isActiveUser;
    final initials = userInitials(context, user.displayName);

    if (user.isManager && active) {
      final diameter = ds.space(isHero ? 86 : 40);
      return Container(
        width: diameter,
        height: diameter,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ds.color.accentVioletBackgroundSecondary,
          shape: BoxShape.circle,
        ),
        child: isHero
            ? DsText.title2(
                initials,
                color: ds.color.accentVioletForegroundSecondary,
              )
            : DsText.body(
                initials,
                color: ds.color.accentVioletForegroundSecondary,
              ),
      );
    }

    final avatar = DsAvatar(
      initials,
      size: isHero ? DsAvatarSize.xxxl : DsAvatarSize.base,
    );
    return active ? avatar : Opacity(opacity: DsOpacity.o50, child: avatar);
  }
}

class UserRow extends StatelessWidget {
  final UserData user;

  const UserRow({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final active = user.isActiveUser;
    final last = user.lastLogin;

    Widget? right;
    Widget? badge;
    if (!active) {
      badge = DsBadge.textBasic(tr.tmInactive);
    }
    if (user.syncMark == UserSyncMark.failed) {
      right = DsBadge.text(tr.userSyncFailed, type: DsBadgeType.negative);
    } else if (user.syncMark == UserSyncMark.pending) {
      right = DsBadge.text(
        user.isLocalOnly ? tr.userInvitePending : tr.userSyncPending,
        type: DsBadgeType.warning,
      );
    } else if (active) {
      right = user.isInvited
          ? DsBadge.text(tr.tmInvited, type: DsBadgeType.warning)
          : DsText.footnote(
              last != null ? userLastSignInShort(context, last) : tr.tmNever,
              color: ds.color.globalForegroundTertiary,
            );
    }

    return DsListItem(
      onTap: () => openUserDetail(context, user),
      leading: UserAvatar(user: user),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ds.space.xs,
        children: [
          ?right,
          DsIcon(
            PhosphorIconsRegular.caretRight,
            size: ds.space.md,
            mirrorInRtl: true,
            color: ds.color.globalForegroundDisabled,
          ),
        ],
      ),
      child: DsListText.twoLine(
        user.displayName,
        twoLineType: DsListTextTwoLineType.labelText,
        subtitle: '\u2066${formatUserPhone(user.phone)}\u2069',
        state: active
            ? DsListTextState.defaultState
            : DsListTextState.secondary,
        badge: badge,
      ),
    );
  }
}
