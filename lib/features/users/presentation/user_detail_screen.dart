import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/widgets/page_kit.dart';
import 'package:amana_pos/features/customers/presentation/widgets/customer_format.dart'
    show whatsappNumber;
import 'package:amana_pos/features/users/data/models/responses/user_response_dto.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/features/users/presentation/user_form_screen.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_actions.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_conflict_banner.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_pickers.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_row.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_sign_in_steps.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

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
      trailing: canEditTeamMember(context, live)
          ? DsButton.ghost(
              label: tr.edit,
              onPressed: () => openUserNameForm(context, live),
            )
          : null,
      child: Builder(
        builder: (context) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            DsPage.contentTop(context) + ds.space.xs,
            ds.space.md,
            MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
          ),
          child: _Body(user: live),
        ),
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

  Future<void> _launch(BuildContext context, Uri uri) async {
    final error = context.tr.somethingWentWrong;
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    GlobalSnackBar.show(message: error, isError: true);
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
    final active = user.isActiveUser;
    final invited = active && user.isInvited;
    final phone = user.phone?.trim() ?? '';
    final wa = whatsappNumber(phone);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space(10),
      children: [
        UserConflictBanner(user: user),
        Padding(
          padding: EdgeInsets.only(top: ds.space(6)),
          child: Column(
            children: [
              UserAvatar(user: user, isHero: true),
              SizedBox(height: ds.space(10)),
              KitText(
                user.displayName,
                size: 24,
                weight: 600,
                align: TextAlign.center,
              ),
              if (phone.isNotEmpty)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: KitText(
                    formatUserPhone(phone),
                    size: 16,
                    align: TextAlign.center,
                    color: ds.color.globalForegroundSecondary,
                  ),
                ),
            ],
          ),
        ),
        Row(
          spacing: ds.space.xs,
          children: [
            Expanded(
              child: KitActionTile(
                icon: PhosphorIconsRegular.phone,
                label: tr.cuCall,
                onPressed: phone.isEmpty
                    ? null
                    : () => _launch(context, Uri(scheme: 'tel', path: phone)),
              ),
            ),
            Expanded(
              child: KitActionTile(
                icon: PhosphorIconsRegular.whatsappLogo,
                label: tr.cuWhatsApp,
                onPressed: wa.isEmpty
                    ? null
                    : () => _launch(context, Uri.parse('https://wa.me/$wa')),
              ),
            ),
          ],
        ),
        if (invited && editable && wa.isNotEmpty)
          DecoratedBox(
            decoration: kitCardDecoration(context),
            child: Padding(
              padding: EdgeInsets.all(ds.space(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KitText(tr.tmNotSignedIn, size: 16, weight: 700),
                  SizedBox(height: ds.space(4)),
                  KitText(
                    tr.tmNotSignedInBody,
                    size: 15,
                    color: ds.color.globalForegroundSecondary,
                  ),
                  SizedBox(height: ds.space(12)),
                  KitButton(
                    icon: PhosphorIconsRegular.whatsappLogo,
                    label: tr.tmSendSteps,
                    onPressed: () => sendSignInSteps(context, user),
                  ),
                ],
              ),
            ),
          ),
        KitCard(
          children: [
            KitValueRow(
              label: tr.tmRole,
              value: userRoleLabel(context, user.role),
              onTap: editable ? () => _pickRole(context) : null,
            ),
            if (multiShop)
              KitValueRow(
                label: tr.tmBranch,
                value: shopName(shops, user.defaultShopId) ?? '-',
                onTap: editable ? () => _pickBranch(context) : null,
              ),
          ],
        ),
        if (!invited)
          KitCard(
            children: [
              KitValueRow(
                label: tr.tmLastSignIn,
                value: last != null
                    ? userLastSignInLong(context, last)
                    : tr.tmNever,
              ),
              if (joined != null)
                KitValueRow(
                  label: tr.tmJoined,
                  value: userJoined(context, joined),
                ),
            ],
          ),
        if (editable && active) ...[
          KitActionCard(
            icon: PhosphorIconsRegular.prohibit,
            label: tr.tmDeactivateConfirm,
            onPressed: () => confirmDeactivateUser(context, user),
          ),
          if (!invited) KitFooter(tr.tmDeactivateFoot),
        ],
        if (editable && !active)
          KitActionCard(
            negative: false,
            icon: PhosphorIconsRegular.userCheck,
            label: tr.cuReactivate,
            onPressed: () => reactivateUser(context, user),
          ),
      ],
    );
  }
}
