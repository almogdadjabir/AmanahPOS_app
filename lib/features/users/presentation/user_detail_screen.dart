import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/users/data/models/responses/user_response_dto.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_actions.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_conflict_banner.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_pickers.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_row.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UserDetailScreen extends StatelessWidget {
  final UserData user;

  const UserDetailScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;

    // Live from the bloc, falling back to the user the screen was opened with.
    final live =
        context.select<UserBloc, UserData?>((bloc) {
          for (final u in bloc.state.userList) {
            if (u.id == user.id) return u;
          }
          return null;
        }) ??
        user;

    return DsPage.pushed(
      title: tr.tmTitle,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          ds.space.md,
          MediaQuery.paddingOf(context).top + ds.space.xs,
          ds.space.md,
          MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
        ),
        child: _Body(user: live),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final UserData user;
  const _Body({required this.user});

  Future<void> _pickRole(BuildContext context) async {
    final id = user.id;
    if (id == null) return;
    final current = user.isManager ? 'manager' : 'cashier';
    final picked = await showRolePicker(context, current: current);
    if (picked == null || picked == current || !context.mounted) return;
    await runUserSubmit(
      context,
      OnUpdateUser(userId: id, role: picked),
      successMessage: context.tr.tmUpdated,
    );
  }

  Future<void> _pickBranch(BuildContext context) async {
    final id = user.id;
    final shops = activeShops(context);
    if (id == null || shops.isEmpty) return;
    final current = user.defaultShopId;
    final picked = await showBranchPicker(
      context,
      shops: shops,
      current: current,
    );
    if (picked == null || picked == current || !context.mounted) return;
    await runUserSubmit(
      context,
      OnUpdateUser(userId: id, shopId: picked),
      successMessage: context.tr.tmUpdated,
    );
  }

  Future<void> _toggleActive(BuildContext context, bool on) async {
    if (on) {
      await reactivateUser(context, user);
    } else {
      await confirmDeactivateUser(context, user);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final multiShop = hasMultipleShops(context);
    final shops = activeShops(context);
    final last = user.lastLogin;
    final joined = user.joinedAt;
    final editable = canEditTeamMember(context, user);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.xl,
      children: [
        UserConflictBanner(user: user),
        Column(
          spacing: ds.space.sm,
          children: [
            UserAvatar(user: user, isHero: true),
            DsText.title2(user.displayName, align: TextAlign.center),
            Directionality(
              textDirection: TextDirection.ltr,
              child: DsText.callout(
                formatUserPhone(user.phone),
                color: ds.color.globalForegroundSecondary,
              ),
            ),
          ],
        ),
        DsFormGroup(
          children: [
            DsFormRow(
              label: tr.tmRole,
              onTap: editable ? () => _pickRole(context) : null,
              hasChevron: editable,
              child: _Value(userRoleLabel(context, user.role)),
            ),
            if (multiShop)
              DsFormRow(
                label: tr.tmBranch,
                onTap: editable ? () => _pickBranch(context) : null,
                hasChevron: editable,
                child: _Value(shopName(shops, user.defaultShopId) ?? '-'),
              ),
          ],
        ),
        DsFormGroup(
          children: [
            DsFormRow(
              label: tr.tmLastSignIn,
              child: _Value(
                last != null ? userLastSignInLong(context, last) : tr.tmNever,
              ),
            ),
            if (joined != null)
              DsFormRow(
                label: tr.tmJoined,
                child: _Value(userJoined(context, joined)),
              ),
          ],
        ),
        if (editable)
          DsFormGroup(
            footer: tr.tmCanSignInFoot,
            children: [
              DsSwitchRow(
                title: tr.tmCanSignIn,
                value: user.isActiveUser,
                onChanged: (v) => _toggleActive(context, v),
              ),
            ],
          ),
      ],
    );
  }
}

class _Value extends StatelessWidget {
  final String text;
  const _Value(this.text);

  @override
  Widget build(BuildContext context) => DsText.body(
    text,
    color: context.ds.color.globalForegroundSecondary,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    align: TextAlign.end,
  );
}
