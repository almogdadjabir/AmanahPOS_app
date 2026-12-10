import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/motion/motion_route.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart'
    show ltrIsolate;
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSectionHeader(title),
        KitCard(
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
                        onPressed: () =>
                            confirmDeactivateUser(context, users[i]),
                      )
                    else
                      DsSwipeAction(
                        label: tr.cuReactivate,
                        icon: PhosphorIconsRegular.userCheck,
                        tone: DsSwipeTone.brand,
                        onPressed: () => reactivateUser(context, users[i]),
                      ),
                  ],
                  child: UserRow(
                    key: ValueKey(users[i].id ?? i),
                    user: users[i],
                  ),
                ),
          ],
        ),
      ],
    );
  }
}

/// Round initials: 44 in a row, 88 on the person's page. Managers get the
/// violet tint, inactive members are dimmed.
class UserAvatar extends StatelessWidget {
  final UserData user;
  final bool isHero;

  const UserAvatar({super.key, required this.user, this.isHero = false});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final active = user.isActiveUser;
    final manager = user.isManager && active;
    final side = ds.space(isHero ? 88 : 44);
    final avatar = Container(
      width: side,
      height: side,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: manager
            ? ds.color.accentVioletBackgroundSecondary
            : ds.brand.brandBackgroundSecondary,
        shape: BoxShape.circle,
      ),
      child: KitText(
        userInitials(context, user.displayName),
        size: isHero ? 30 : 15,
        weight: 600,
        // violet600, the sample's ink on the violet tint.
        color: manager
            ? ds.color.accentVioletBackgroundPrimary
            : ds.brand.brandForegroundPrimary,
        maxLines: 1,
      ),
    );

    return active ? avatar : Opacity(opacity: DsOpacity.o50, child: avatar);
  }
}

/// Name over branch (the phone with one branch, the role when inactive), then
/// a sync pill, "Invited" or the last sign-in.
class UserRow extends StatelessWidget {
  final UserData user;

  const UserRow({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final active = user.isActiveUser;
    final last = user.lastLogin;
    final branch = hasMultipleShops(context)
        ? shopName(activeShops(context), user.defaultShopId)
        : null;

    Widget? right;
    if (user.syncMark == UserSyncMark.failed) {
      right = KitPill(tr.userSyncFailed, tone: KitPillTone.negative);
    } else if (user.syncMark == UserSyncMark.pending) {
      right = KitPill(
        user.isLocalOnly ? tr.userInvitePending : tr.userSyncPending,
        tone: KitPillTone.warning,
      );
    } else if (active) {
      right = user.isInvited
          ? KitPill(tr.tmInvited, tone: KitPillTone.warning)
          : KitText(
              last != null ? userLastSignInShort(context, last) : tr.tmNever,
              size: 13,
              color: ds.color.globalForegroundSecondary,
            );
    }

    return KitRow(
      onTap: () => openUserDetail(context, user),
      leading: UserAvatar(user: user),
      title: user.displayName,
      subtitle: !active
          ? userRoleLabel(context, user.role)
          : (branch != null && branch.isNotEmpty)
          ? branch
          : ltrIsolate(formatUserPhone(user.phone)),
      muted: !active,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ds.space(12),
        children: [?right, const KitCaret()],
      ),
    );
  }
}
