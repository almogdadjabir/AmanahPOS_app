import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/config/router/route_strings.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/features/reports_share/report_share_sheet.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart';
import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:amana_pos/features/sales_history/presentation/all_products_screen.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/report_range_math.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_bloc.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_event.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_footer.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_links.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_payment_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_period_bar.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_range_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_returns_sheet.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_states.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_overview.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_sections.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/report_text.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/reports/sales_share_doc.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sales reports: the period and its dates, one sentence and one number, the
/// change against the period before, bars to scrub, what stood out, the money,
/// best sellers and the busiest hours. Needs a [SalesReportBloc] above it
/// (see RouteStrings.reportsScreen).
///
/// [showMoney] false is the cashier view: counts and quantities only. When
/// null it follows the signed-in role.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, this.showMoney});

  final bool? showMoney;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  /// How far the large title scrolls before the bar's title takes over.
  static const double _titleThreshold = 36;

  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _titleInBar = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      _titleInBar.value = _scroll.offset > context.ds.space(_titleThreshold);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _titleInBar.dispose();
    super.dispose();
  }

  bool _money(BuildContext context) {
    if (widget.showMoney != null) return widget.showMoney!;
    try {
      return context.read<AuthBloc>().state.permissions.canSeeCost;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _refresh(BuildContext context) async {
    final bloc = context.read<SalesReportBloc>();
    await pullReportData();
    bloc.add(const SalesReportRefreshed());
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

  static String _dates(BuildContext context, SalesReportState s) => periodDates(
    context.tr,
    Localizations.localeOf(context).toLanguageTag(),
    s.preset,
    s.offset,
    s.from ?? DateTime.tryParse(s.report?.rangeFrom ?? ''),
    s.to ?? DateTime.tryParse(s.report?.rangeTo ?? ''),
  );

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final money = _money(context);
    final bottom = MediaQuery.viewPaddingOf(context).bottom + ds.space.xl;

    final scroll = CustomScrollView(
      controller: _scroll,
      clipBehavior: Clip.none,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(top: DsPage.contentTop(context)),
          sliver: Builder(
            builder: (context) => CupertinoSliverRefreshControl(
              onRefresh: () => _refresh(context),
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: ds.space.md),
          sliver: SliverToBoxAdapter(child: DsLargeTitle(title: tr.rpTitle)),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            0,
            ds.space.md,
            ds.space.sm,
          ),
          sliver: const SliverToBoxAdapter(child: _Period()),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(ds.space.md, 0, ds.space.md, bottom),
          sliver: SliverToBoxAdapter(child: _Body(money: money)),
        ),
      ],
    );

    return BlocBuilder<SalesReportBloc, SalesReportState>(
      buildWhen: (a, b) =>
          a.status != b.status ||
          a.report != b.report ||
          a.preset != b.preset ||
          a.offset != b.offset ||
          a.from != b.from ||
          a.to != b.to,
      builder: (context, state) {
        final canShare =
            state.status == SalesReportBlocStatus.loaded &&
            state.report != null &&
            !state.report!.isEmpty;
        return ValueListenableBuilder<bool>(
          valueListenable: _titleInBar,
          builder: (context, inBar, child) => DsPage.pushed(
            title: tr.rpTitle,
            subtitle: _dates(context, state),
            showTitle: inBar,
            trailing: ReportShareButton(
              onTap: canShare ? () => _share(context, money) : null,
            ),
            child: child!,
          ),
          child: scroll,
        );
      },
    );
  }
}

class _Period extends StatelessWidget {
  const _Period();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SalesReportBloc, SalesReportState>(
      builder: (context, state) {
        final bloc = context.read<SalesReportBloc>();
        return ReportPeriodBar(
          preset: state.preset,
          offset: state.offset,
          dates: _ReportsScreenState._dates(context, state),
          onPreset: (p) => bloc.add(SalesReportRangeChanged(preset: p)),
          onOffset: (o) => bloc.add(
            SalesReportRangeChanged(preset: state.preset, offset: o),
          ),
          onCustom: () => _ReportsScreenState._pickCustom(context),
        );
      },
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
        final Widget child;
        if (report != null && state.status != SalesReportBlocStatus.failure) {
          child = report.isEmpty
              ? _Empty(state: state, money: money)
              : _Content(state: state, report: report, money: money);
        } else {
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
        }
        // The old numbers stay, slightly faded, while the new ones load.
        return AnimatedOpacity(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 150),
          opacity: state.status == SalesReportBlocStatus.loading ? 0.5 : 1,
          child: child,
        );
      },
    );
  }
}

/// Nothing sold. For today it says how yesterday went and goes there.
class _Empty extends StatelessWidget {
  const _Empty({required this.state, required this.money});

  final SalesReportState state;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final previous = state.previous;
    if (state.preset != ReportPreset.today ||
        state.offset != 0 ||
        previous == null) {
      return ReportMessageCard.empty(context);
    }
    final count = previous.summary.salesCount;
    return DsEmptyView(
      icon: PhosphorIconsRegular.chartBar,
      title: tr.rpNoSalesYet,
      message: money
          ? tr.rpYesterdaySold(
              '${saleNumber(previous.summary.netSalesAmount)} '
              '${reportUnit(tr, previous.currency)}',
              count,
            )
          : '${tr.rpYesterday}: ${tr.rpSalesOnly(count)}',
      actionLabel: tr.rpSeeYesterday,
      onAction: () => context.read<SalesReportBloc>().add(
        const SalesReportRangeChanged(preset: ReportPreset.today, offset: 1),
      ),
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
    final days = _days;
    final hasHours = report.peakHours.any(
      (h) => h.amount > 0 || h.salesCount > 0,
    );
    final hasDays = report.dayOfWeek.any(
      (d) => d.amount > 0 || d.salesCount > 0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SalesOverview(
          report: report,
          previous: state.previous,
          preset: state.preset,
          money: money,
          previousSoFar: state.previousSoFar,
          offset: state.offset,
          updatedAt: state.updatedAt,
        ),
        SalesInsightsCard(
          report: report,
          previous: state.previous,
          money: money,
        ),
        SalesPaymentsCard(
          report: report,
          money: money,
          onReturns: () {
            final from = state.from ?? DateTime.tryParse(report.rangeFrom);
            final to = state.to ?? DateTime.tryParse(report.rangeTo);
            if (from == null || to == null) return;
            showReportReturnsSheet(
              context,
              from: from,
              to: to,
              currency: report.currency,
              shopId: context.read<PosBloc>().state.selectedShopId,
              tenantId: context.read<AuthBloc>().state.defaultBusiness?.id,
            );
          },
          onMethod: (method) async {
            final from = state.from ?? DateTime.tryParse(report.rangeFrom);
            final to = state.to ?? DateTime.tryParse(report.rangeTo);
            if (from == null || to == null) return;
            // Explain the figure first: the list below only holds the sales.
            final open = money
                ? await showReportPaymentSheet(
                    context,
                    method: method,
                    currency: report.currency,
                  )
                : true;
            if (open != true || !context.mounted) return;
            openReportSales(
              context,
              method: method.method == 'unknown' ? '' : method.method,
              from: from,
              to: to,
            );
          },
        ),
        SalesCollectionsCard(
          report: report,
          money: money,
          onDebts: () =>
              Navigator.of(context).pushNamed(RouteStrings.debtsScreen),
        ),
        SalesProfitCard(report: report, money: money),
        SalesStockWatchCard(report: report),
        SalesBestSellersCard(
          report: report,
          money: money,
          onProduct: (id) => openReportProduct(context, id),
          onSeeAll: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AllProductsScreen(
                products: report.topProducts,
                previous: state.previous?.topProducts ?? const [],
                money: money,
                currency: reportUnit(context.tr, report.currency),
                unsold: report.unsoldProducts,
              ),
            ),
          ),
        ),
        SalesCategoriesCard(report: report, money: money),
        SalesReturnedCard(
          report: report,
          money: money,
          onProduct: (id) => openReportProduct(context, id),
        ),
        if (days > 1 && hasHours)
          SalesPeakHoursCard(report: report, money: money),
        if (days >= 7 && hasDays)
          SalesDayOfWeekCard(report: report, money: money),
        ReportFooter(state: state),
      ],
    );
  }
}
