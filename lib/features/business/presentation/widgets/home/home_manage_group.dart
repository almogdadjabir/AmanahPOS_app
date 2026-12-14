import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_card.dart';
import 'package:amana_pos/features/users/presentation/bloc/users_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Shops, Team, Sales history, Reports as a grouped list.
class HomeManageGroup extends StatelessWidget {
  final BusinessData data;

  const HomeManageGroup({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final counts = data.counts;
    // Server counts when present; loaded lists only as a fallback.
    final loadedUsers = context.select((UserBloc b) => b.state.userList.length);
    final shops = counts?.shopsActive ?? data.shopCount ?? 0;
    final users = counts?.usersActive ?? loadedUsers;
    final nav = Navigator.of(context);
    final canSeeReports = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.canAccessReports,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionLabel(tr.homeManage),
        DsList(
          hasBackground: true,
          hasDivider: true,
          children: [
            // One branch: nothing to manage here. Adding a second one lives
            // under Shop details.
            if (shops > 1)
              _ManageRow(
                icon: PhosphorIconsRegular.storefront,
                fill: ds.brand.brandBackgroundPrimary,
                title: tr.bizShopsTitle,
                value: tr.homeShopsCount(shops),
                onTap: () => nav.pushNamed(
                  RouteStrings.shopManagementScreen,
                  arguments: {'businessData': data},
                ),
              ),
            _ManageRow(
              icon: PhosphorIconsRegular.usersThree,
              fill: ds.color.accentOrangeBackgroundPrimary,
              title: tr.settingsCashiers,
              value: tr.homeUsersCount(users),
              onTap: () => nav.pushNamed(RouteStrings.cashiersScreen),
            ),
            _ManageRow(
              icon: PhosphorIconsRegular.receipt,
              fill: ds.color.accentVioletBackgroundPrimary,
              title: tr.homeSalesHistory,
              value: tr.homeSalesHint,
              onTap: () => nav.pushNamed(RouteStrings.salesHistoryScreen),
            ),
            if (canSeeReports)
              _ManageRow(
                icon: PhosphorIconsRegular.chartBar,
                fill: ds.brand.brandBackgroundPrimary,
                title: tr.navReports,
                value: tr.homeReportsPerformance,
                onTap: () => nav.pushNamed(RouteStrings.reportsScreen),
              ),
          ],
        ),
      ],
    );
  }
}

class _ManageRow extends StatelessWidget {
  final IconData icon;
  final Color fill;
  final String title;
  final String value;
  final VoidCallback onTap;

  const _ManageRow({
    required this.icon,
    required this.fill,
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return DsListItem(
      onTap: onTap,
      leading: DsListLeading.glyphChild(
        Container(
          width: ds.space(36),
          height: ds.space(36),
          decoration: ShapeDecoration(
            color: fill,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.radius.sm),
            ),
          ),
          child: Center(
            child: DsIcon(
              icon,
              size: ds.space(20),
              color: ds.color.globalForegroundOnAccent,
            ),
          ),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ds.space.xs,
        children: [
          Flexible(
            child: DsText.subheadline(
              value,
              color: ds.color.globalForegroundTertiary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const DsListTrailing(variant: DsListTrailingVariant.chevron),
        ],
      ),
      child: DsListText.oneLine(title),
    );
  }
}
