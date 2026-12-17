import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/sync_flags.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_format.dart';
import 'package:amana_pos/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:amana_pos/features/sync/presentation/widgets/sync_badge.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

/// Large "Today" title, the date, and the data status at the end.
class HomeHeader extends StatelessWidget {
  final DashboardSummary? summary;
  final bool loading;

  const HomeHeader({super.key, required this.summary, required this.loading});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final s = summary;

    final (label, color) = loading || s == null
        ? (null, ds.color.globalForegroundTertiary)
        : s.includesLocalPendingSales
        ? (tr.homeStatusOffline, ds.color.systemWarningForegroundPrimary)
        : s.source == DashboardSummarySource.cache
        ? (tr.homeStatusCached, ds.color.globalForegroundTertiary)
        : (tr.homeStatusLive, ds.color.systemPositiveForegroundPrimary);

    return DsLargeTitle(
      title: tr.today,
      subtitle: homeDate(
        s?.today.date ?? getIt<BusinessClock>().today().iso,
        locale,
      ),
      trailing: kSyncEngineEnabled
          ? const SyncBadge(hideWhenSynced: true)
          : label == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: ds.space.xs,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(dimension: ds.space(8)),
                ),
                DsText.caption1(label, color: color),
              ],
            ),
    );
  }
}
