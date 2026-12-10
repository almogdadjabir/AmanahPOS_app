import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/reports_share/report_share_sheet.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/presentation/all_products_screen.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/report_range_math.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_event.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_range_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_states.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_overview.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_sections.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_share_doc.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Sales reports: one sentence and one number, the change against the
/// previous period, bars to scrub, what stood out, how it was paid, best
/// sellers and the busiest hours. Needs a [SalesReportBloc] above it (see
/// RouteStrings.reportsScreen).
///
/// [showMoney] false is the cashier view: counts and quantities only. When
/// null it follows the signed-in role.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key, this.showMoney});

  final bool? showMoney;

  bool _money(BuildContext context) {
    if (showMoney != null) return showMoney!;
    try {
      return context.read<AuthBloc>().state.permissions.canSeeCost;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _refresh(BuildContext context) async {
    final bloc = context.read<SalesReportBloc>()
      ..add(const SalesReportRefreshed());
    await bloc.stream
        .firstWhere((s) => s.status != SalesReportBlocStatus.loading)
        .timeout(const Duration(seconds: 8), onTimeout: () => bloc.state);
  }

  static Future<void> _pickCustom(BuildContext context) async {
    final bloc = context.read<SalesReportBloc>();
    final range = await showReportRangeSheet(
      context,
      initial: bloc.state.customRange,
    );
    if (range == null) return;
    bloc.add(
      SalesReportRangeChanged(preset: ReportPreset.custom, customRange: range),
    );
  }

  Future<void> _share(BuildContext context, bool money) async {
    final state = context.read<SalesReportBloc>().state;
    if (state.report == null) return;
    final tr = context.tr;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    await shareReport(
      context,
      (name) => buildSalesShareDoc(
        state: state,
        tr: tr,
        locale: locale,
        money: money,
        isRtl: rtl,
        businessName: name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final money = _money(context);
    final bottom = MediaQuery.viewPaddingOf(context).bottom + ds.space.xl;

    return BlocSelector<SalesReportBloc, SalesReportState, bool>(
      selector: (s) => s.report != null && !s.report!.isEmpty,
      builder: (context, canShare) => DsPage.pushed(
        title: tr.rpTitle,
        showTitle: false,
        trailing: ReportShareButton(
          onTap: canShare ? () => _share(context, money) : null,
        ),
        child: CustomScrollView(
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(top: DsPage.contentTop(context)),
              sliver: CupertinoSliverRefreshControl(
                onRefresh: () => _refresh(context),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: ds.space.md),
              sliver: SliverToBoxAdapter(
                child: DsLargeTitle(title: tr.rpTitle),
              ),
            ),
            SliverPersistentHeader(
              floating: true,
              delegate: ReportChipsHeaderDelegate(
                extent: ds.space(54),
                background: ds.color.globalBackgroundBase,
                child: _Chips(
                  onPreset: (p) => context.read<SalesReportBloc>().add(
                    SalesReportRangeChanged(preset: p),
                  ),
                  onCustom: () => _pickCustom(context),
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                ds.space.xs2 / 2,
                ds.space.md,
                bottom,
              ),
              sliver: SliverToBoxAdapter(child: _Body(money: money)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.onPreset, required this.onCustom});

  final ValueChanged<ReportPreset> onPreset;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final items = <(ReportPreset, String)>[
      (ReportPreset.today, tr.rpToday),
      (ReportPreset.thisWeek, tr.rpWeek),
      (ReportPreset.thisMonth, tr.rpMonth),
      (ReportPreset.custom, tr.rpCustom),
    ];
    return BlocSelector<SalesReportBloc, SalesReportState, ReportPreset>(
      selector: (s) => s.preset,
      builder: (context, preset) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        // Chips keep their own height; see SalesFilterBar.
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) DsGap.h(ds.space.xs),
              if (items[i].$1 == ReportPreset.custom && preset != items[i].$1)
                DsChip.disclosure(items[i].$2, onTap: onCustom)
              else
                DsChip.common(
                  items[i].$2,
                  compact: true,
                  selected: preset == items[i].$1,
                  onTap: items[i].$1 == ReportPreset.custom
                      ? onCustom
                      : () => onPreset(items[i].$1),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.money});

  final bool money;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SalesReportBloc, SalesReportState>(
      builder: (context, state) {
        final report = state.report;
        if (report != null && state.status != SalesReportBlocStatus.failure) {
          // A refresh keeps the numbers on screen while it runs.
          return report.isEmpty
              ? ReportMessageCard.empty(context)
              : _Content(state: state, report: report, money: money);
        }
        switch (state.status) {
          case SalesReportBlocStatus.initial:
          case SalesReportBlocStatus.loading:
            return const ReportSkeleton();
          case SalesReportBlocStatus.failure:
            return ReportMessageCard.error(
              context,
              onRetry: () => context.read<SalesReportBloc>().add(
                const SalesReportRefreshed(),
              ),
            );
          case SalesReportBlocStatus.loaded:
            return ReportMessageCard.empty(context);
        }
      },
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.state,
    required this.report,
    required this.money,
  });

  final SalesReportState state;
  final SalesReport report;
  final bool money;

  int get _days {
    final from = DateTime.tryParse(report.rangeFrom);
    final to = DateTime.tryParse(report.rangeTo);
    if (from == null || to == null) return report.trend.points.length;
    return rangeDays(from, to);
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final days = _days;
    final hasHours = report.peakHours.any(
      (h) => h.amount > 0 || h.salesCount > 0,
    );
    final hasDays = report.dayOfWeek.any(
      (d) => d.amount > 0 || d.salesCount > 0,
    );
    final stamp = DateFormat(
      'HH:mm',
      'en_US',
    ).format(state.updatedAt ?? DateTime.now());
    final updated = state.offline
        ? tr.rpUpdatedOffline(stamp)
        : tr.rpUpdated(stamp);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.offline)
          Padding(
            padding: EdgeInsets.only(bottom: ds.space.xs),
            child: Row(
              spacing: ds.space.xs,
              children: [
                DsIcon(
                  PhosphorIconsRegular.wifiSlash,
                  size: 16,
                  color: ds.color.systemWarningForegroundPrimary,
                ),
                Expanded(
                  child: DsText.footnote(
                    updated,
                    color: ds.color.systemWarningForegroundPrimary,
                  ),
                ),
              ],
            ),
          ),
        SalesOverview(
          report: report,
          previous: state.previous,
          preset: state.preset,
          money: money,
        ),
        SalesInsightsCard(
          report: report,
          previous: state.previous,
          money: money,
        ),
        SalesPaymentsCard(report: report, money: money),
        SalesBestSellersCard(
          report: report,
          money: money,
          onSeeAll: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AllProductsScreen(
                products: report.topProducts,
                previous: state.previous?.topProducts ?? const [],
                money: money,
                currency: report.currency,
              ),
            ),
          ),
        ),
        SalesCategoriesCard(report: report, money: money),
        if (days > 1 && hasHours)
          SalesPeakHoursCard(report: report, money: money),
        if (days >= 7 && hasDays)
          SalesDayOfWeekCard(report: report, money: money),
        Padding(
          padding: EdgeInsets.only(top: ds.space.md, bottom: ds.space.xs2),
          child: Center(
            child: DsText.footnote(
              updated,
              align: TextAlign.center,
              color: state.offline
                  ? ds.color.systemWarningForegroundPrimary
                  : ds.color.globalForegroundTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
