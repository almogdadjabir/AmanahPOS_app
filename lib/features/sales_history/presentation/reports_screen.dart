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
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/app_filter_chip.dart';
import 'package:amana_pos/widgets/app_large_title.dart';
import 'package:amana_pos/widgets/directional_icon.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    HapticFeedback.selectionClick();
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
    final colors = context.appColors;
    final money = _money(context);
    final bottom = MediaQuery.viewPaddingOf(context).bottom + AppDims.s6;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            BlocSelector<SalesReportBloc, SalesReportState, bool>(
              selector: (s) => s.report != null && !s.report!.isEmpty,
              builder: (context, canShare) => _NavBar(
                onShare: canShare ? () => _share(context, money) : null,
              ),
            ),
            Expanded(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  CupertinoSliverRefreshControl(
                    onRefresh: () => _refresh(context),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
                    sliver: SliverToBoxAdapter(
                      child: AppLargeTitle(title: tr.rpTitle),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: ReportChipsHeaderDelegate(
                      background: colors.background,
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
                      AppDims.s4,
                      2,
                      AppDims.s4,
                      bottom,
                    ),
                    sliver: SliverToBoxAdapter(child: _Body(money: money)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Back and Share. The text never grows past 1.3x so the bar keeps its 44.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.onShare});

  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      ),
      child: SizedBox(
        height: 44,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Pressable(
                onTap: () => Navigator.of(context).maybePop(),
                child: SizedBox(
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        DirectionalIcon(
                          icon: PhosphorIconsRegular.caretLeft,
                          size: 22,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          context.tr.navHome,
                          style: TextStyle(fontSize: 17, color: colors.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              ReportShareButton(onTap: onShare),
            ],
          ),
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
    final tr = context.tr;
    final items = <(ReportPreset, String)>[
      (ReportPreset.today, tr.rpToday),
      (ReportPreset.thisWeek, tr.rpWeek),
      (ReportPreset.thisMonth, tr.rpMonth),
      (ReportPreset.custom, tr.rpCustom),
    ];
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
      ),
      child: BlocSelector<SalesReportBloc, SalesReportState, ReportPreset>(
        selector: (s) => s.preset,
        builder: (context, preset) => ListView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppDims.s4,
            vertical: 10,
          ),
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: AppDims.s2),
              AppFilterChip(
                label: items[i].$2,
                selected: preset == items[i].$1,
                showCaret: items[i].$1 == ReportPreset.custom,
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
    final colors = context.appColors;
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
            padding: const EdgeInsets.only(bottom: AppDims.s2),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsRegular.wifiSlash,
                  size: 16,
                  color: colors.warning,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    updated,
                    style: TextStyle(fontSize: 13, color: colors.warning),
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
          padding: const EdgeInsets.only(top: 14, bottom: 4),
          child: Center(
            child: Text(
              updated,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: state.offline ? colors.warning : colors.textHint,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
