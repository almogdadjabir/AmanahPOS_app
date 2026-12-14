import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/users/data/models/responses/user_response_dto.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_actions.dart';
import 'package:amana_pos/features/users/presentation/widgets/user_format.dart';
import 'package:flutter/widgets.dart';

/// A refused team change the owner has to decide on. Nothing is applied
/// without a tap: "Apply mine again" re-sends it against the member's
/// current server version, "Dismiss" shows the server state.
class UserConflictBanner extends StatefulWidget {
  final UserData user;
  const UserConflictBanner({super.key, required this.user});

  @override
  State<UserConflictBanner> createState() => _UserConflictBannerState();
}

class _UserConflictBannerState extends State<UserConflictBanner> {
  UserEvent? _running;
  bool get _busy => _running != null;

  Future<void> _run(UserEvent event) async {
    if (_busy) return;
    setState(() => _running = event);
    try {
      await runUserSubmit(context, event);
    } on StateError {
      // The bloc closed while the change was running (screen left).
    } finally {
      if (mounted) setState(() => _running = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final c = user.conflict;
    if (c == null) return const SizedBox.shrink();
    final ds = context.ds;
    final tr = context.tr;
    final shops = activeShops(context);
    final String body;
    if (c.isVersionConflict) {
      final current = [
        '${tr.tmRole}: ${userRoleLabel(context, user.role)}',
        if (hasMultipleShops(context))
          '${tr.tmBranch}: ${shopName(shops, user.defaultShopId) ?? '-'}',
      ].join(', ');
      body = tr.userConflictBody(
        user.displayName,
        current,
        userChangeSummary(context, c.payload, shops),
      );
    } else if (c.code == 'conflict_unique') {
      body = tr.userPhoneExists;
    } else {
      final reason = c.message?.trim();
      // Never the raw server code: without a message, the generic line.
      body = (reason == null || reason.isEmpty)
          ? tr.somethingWentWrong
          : tr.userChangeRefused(reason);
    }

    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.xl),
      child: Container(
        padding: EdgeInsets.all(ds.space.md),
        decoration: ShapeDecoration(
          color: ds.color.systemNegativeBackgroundSecondary,
          shape: DsShape.adaptive(
            borderRadius: BorderRadius.circular(ds.radius.lg),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ds.space.xs,
          children: [
            DsText.headline(
              tr.userConflictTitle,
              color: ds.color.systemNegativeForegroundSecondary,
            ),
            DsText.subheadline(body),
            Row(
              children: [
                if (c.isVersionConflict)
                  DsButton.ghost(
                    label: tr.userConflictApplyMine,
                    isLoading: _running is OnApplyUserConflict,
                    onPressed: () => _run(OnApplyUserConflict(c.mutationId)),
                  ),
                const Spacer(),
                DsButton.ghost(
                  label: tr.userConflictDismiss,
                  isLoading: _running is OnDismissUserConflict,
                  onPressed: () => _run(OnDismissUserConflict(c.mutationId)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
