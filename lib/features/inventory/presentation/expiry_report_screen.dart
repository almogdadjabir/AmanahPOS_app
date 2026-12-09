import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/db_change_notifier.dart';
import 'package:amana_pos/features/dashboard/presentation/bloc/dashboard_summary_bloc.dart';
import 'package:amana_pos/features/inventory/data/local/expiry_report_store.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/expiry_report_cubit.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_batches_screen.dart';
import 'package:amana_pos/features/inventory/presentation/expiry_share_doc.dart';
import 'package:amana_pos/features/products/data/model/response/category_products_response_dto.dart'
    show ProductData;
import 'package:amana_pos/features/reports_share/report_share_sheet.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart'
    show ReportShareButton;
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_chart.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/expiry_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Opens the Expiry report for [shopId]. Costs are shown only to people who
/// may see them (owner, manager); a cashier sees units and days.
Future<void> openExpiryReport(BuildContext context, {required String shopId}) {
  final showCost = context.read<AuthBloc>().state.permissions.canSeeCost;
  var currency = 'SDG';
  try {
    currency =
        context.read<DashboardSummaryBloc>().state.summary?.currency ?? 'SDG';
  } catch (_) {
    // The summary bloc is not above this route: the default currency.
  }
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ExpiryReportScreen(
        shopId: shopId,
        showCost: showCost,
        currency: currency,
      ),
    ),
  );
}

/// The Expiry report: one sentence that says how bad it is, a chart to
/// scrub, what to do first, where the money is and what will not sell in
/// time. Every number is an indexed SQL answer.
class ExpiryReportScreen extends StatefulWidget {
  const ExpiryReportScreen({
    super.key,
    required this.shopId,
    required this.showCost,
    required this.currency,
    this.cubit,
    this.store,
    this.clock,
  });

  final String shopId;
  final bool showCost;
  final String currency;

  /// Tests inject a cubit; the app builds its own.
  final ExpiryReportCubit? cubit;
  final ExpiryReportStore? store;
  final DateTime Function()? clock;

  @override
  State<ExpiryReportScreen> createState() => _ExpiryReportScreenState();
}

class _ExpiryReportScreenState extends State<ExpiryReportScreen> {
  late final ExpiryReportCubit _cubit;
  late final bool _ownsCubit;

  @override
  void initState() {
    super.initState();
    final injected = widget.cubit;
    _ownsCubit = injected == null;
    _cubit =
        injected ??
        ExpiryReportCubit(
          store: widget.store ?? getIt<ExpiryReportStore>(),
          shopId: widget.shopId,
          byCost: widget.showCost,
          changes: getIt<DbChangeNotifier>().changes,
        );
  }

  @override
  void dispose() {
    if (_ownsCubit) _cubit.close();
    super.dispose();
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  void _openBatches(BatchFilter f) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExpiryBatchesScreen(
          shopId: widget.shopId,
          showCost: widget.showCost,
          currency: widget.currency,
          initialFilter: f,
          clock: widget.clock,
        ),
      ),
    );
  }

  Future<void> _share(BuildContext context) async {
    final tr = context.tr;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final now = _now();
    String nameOf(ProductData p) => productDisplayName(context, p);
    await shareReport(
      context,
      (name) => buildExpiryShareDoc(
        tr: tr,
        locale: locale,
        isRtl: rtl,
        businessName: name,
        cubit: _cubit,
        showCost: widget.showCost,
        currency: widget.currency,
        nameOf: nameOf,
        now: now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ctx = _Ctx(
      showCost: widget.showCost,
      currency: widget.currency,
      now: _now,
      openBatches: _openBatches,
    );
    return BlocProvider.value(
      value: _cubit,
      child: DsPage.pushed(
        title: tr.xrTitle,
        trailing: BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
          buildWhen: (p, c) => p.status != c.status,
          builder: (context, s) => ReportShareButton(
            onTap: s.status == ExpiryReportStatus.ready
                ? () => _share(context)
                : null,
          ),
        ),
        child: BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
          buildWhen: (p, c) => p.status != c.status,
          builder: (context, s) {
            if (s.status == ExpiryReportStatus.failed) {
              return Center(
                child: DsErrorView(
                  title: tr.somethingWentWrong,
                  message: tr.pcErrorBody,
                  retryLabel: tr.retry,
                  icon: PhosphorIconsRegular.wifiSlash,
                  onRetry: _cubit.load,
                ),
              );
            }
            if (s.status == ExpiryReportStatus.loading) {
              return const Center(child: DsSpinner());
            }
            return _Body(ctx: ctx);
          },
        ),
      ),
    );
  }
}

/// What the sections need besides the cubit.
class _Ctx {
  const _Ctx({
    required this.showCost,
    required this.currency,
    required this.now,
    required this.openBatches,
  });

  final bool showCost;
  final String currency;
  final DateTime Function() now;
  final void Function(BatchFilter) openBatches;
}

class _Body extends StatelessWidget {
  const _Body({required this.ctx});

  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return ListView(
      clipBehavior: Clip.none,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        ds.space.md,
        MediaQuery.paddingOf(context).top + ds.space.sm,
        ds.space.md,
        MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
      ),
      children: [
        _Headline(ctx: ctx),
        DsGap.v(ds.space.sm),
        const _RangeControl(),
        DsGap.v(ds.space.sm),
        _ChartCard(ctx: ctx),
        _ScrubList(ctx: ctx),
        DsGap.v(ds.space.sm),
        _TipsCard(ctx: ctx),
        DsGap.v(ds.space.sm),
        _CategoryCard(ctx: ctx),
        DsGap.v(ds.space.sm),
        _ForecastCard(ctx: ctx),
        DsGap.v(ds.space.sm),
        DsButton.secondary(
          label: context.tr.xrSeeAll,
          size: DsButtonSize.md,
          onPressed: () => ctx.openBatches(BatchFilter.all),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsSurface(
      level: DsSurfaceLevel.elevated,
      padding: EdgeInsets.all(ds.space.md),
      radius: DsRadius.xl,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title, {this.sub});

  final String title;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DsText.headline(title),
          if (sub != null)
            DsText.footnote(sub!, color: ds.color.globalForegroundSecondary),
        ],
      ),
    );
  }
}

String _qty(double v) => formatQty(v);

class _Headline extends StatelessWidget {
  const _Headline({required this.ctx});

  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data,
      builder: (context, s) {
        final h = context.read<ExpiryReportCubit>().headline;
        final none = h.weekBatches == 0 && h.expiredBatches == 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ds.space.xs2,
          children: [
            DsText.subheadline(
              tr.xrHeadlineWeek,
              color: ds.color.globalForegroundSecondary,
            ),
            DsAmount(
              value: ctx.showCost ? expiryMoney(h.weekCost) : _qty(h.weekUnits),
              unit: ctx.showCost
                  ? '${ctx.currency} · ${tr.xrAtCost}'
                  : tr.xrUnitsWord,
              size: DsAmountSize.title1,
              align: DsAmountAlign.start,
              unitColor: ds.color.globalForegroundTertiary,
            ),
            if (none)
              DsText.subheadline(
                tr.xrNothingWeek,
                color: ds.color.globalForegroundSecondary,
              )
            else
              Wrap(
                spacing: ds.space.xs,
                children: [
                  if (h.weekBatches > 0)
                    DsText.subheadline(
                      tr.xrBatchesUnits('${h.weekBatches}', _qty(h.weekUnits)),
                    ),
                  if (h.expiredBatches > 0)
                    DsText.subheadline(
                      tr.xrExpiredSummary(
                        '${h.expiredBatches}',
                        _qty(h.expiredUnits),
                      ),
                      color: ds.color.systemNegativeForegroundPrimary,
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _RangeControl extends StatelessWidget {
  const _RangeControl();

  static const List<ExpiryRange> _ranges = [
    ExpiryRange.twoWeeks,
    ExpiryRange.month,
    ExpiryRange.quarter,
  ];

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocSelector<ExpiryReportCubit, ExpiryReportState, ExpiryRange>(
      selector: (s) => s.range,
      builder: (context, range) => DsSegmentedControl(
        selectedIndex: _ranges.indexOf(range),
        onChanged: (i) =>
            context.read<ExpiryReportCubit>().setRange(_ranges[i]),
        segments: [
          DsSegment(tr.xrRange14),
          DsSegment(tr.xrRange30),
          DsSegment(tr.xrRange90),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.ctx});

  final _Ctx ctx;

  String _bucketLabel(
    BuildContext context,
    ExpiryReportCubit cubit,
    ExpiryRange range,
    int i,
  ) {
    final tr = context.tr;
    if (i == 0) return tr.xrEarlier;
    final locale = Localizations.localeOf(context).toString();
    final start = DateTime.parse(
      cubit.store.plus((i - range.pastBuckets) * range.bucketDays),
    );
    if (range.bucketDays == 1) return DateFormat.MMMEd(locale).format(start);
    final end = start.add(Duration(days: range.bucketDays - 1));
    final f = DateFormat.MMMd(locale);
    return '${f.format(start)} – ${f.format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) =>
          p.data != c.data || p.scrub != c.scrub || p.range != c.range,
      builder: (context, s) {
        final cubit = context.read<ExpiryReportCubit>();
        final data = cubit.chart;
        if (data == null || data.range != s.range) {
          return DsGap.v(ds.space(230));
        }
        final range = data.range;
        final byCost = ctx.showCost;
        double metric(ExpiryBucket b) => byCost ? b.cost : b.units;
        var maxV = 0.0;
        for (final b in data.buckets) {
          if (metric(b) > maxV) maxV = metric(b);
        }
        final sel = s.scrub;
        final String valueText;
        final String caption;
        if (sel != null && sel < data.buckets.length) {
          final b = data.buckets[sel];
          valueText = byCost ? expiryMoney(b.cost) : _qty(b.units);
          caption =
              '${_bucketLabel(context, cubit, range, sel)} · ${tr.xrBatchesCount('${b.batches}')}';
        } else {
          var total = 0.0;
          for (var i = range.todayBucket; i < data.buckets.length; i++) {
            total += metric(data.buckets[i]);
          }
          valueText = byCost ? expiryMoney(total) : _qty(total);
          caption = tr.xrExpiringIn('${range.days}');
        }
        final unit = byCost ? ctx.currency : tr.xrUnitsWord;
        return _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ds.space.xs,
            children: [
              Row(
                spacing: ds.space.xs,
                children: [
                  DsAmount(
                    value: valueText,
                    unit: unit,
                    size: DsAmountSize.title3,
                    unitColor: ds.color.globalForegroundTertiary,
                  ),
                  Expanded(
                    child: DsText.footnote(
                      caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      align: TextAlign.end,
                      color: ds.color.globalForegroundSecondary,
                    ),
                  ),
                ],
              ),
              ExpiryChartView(
                data: data,
                byCost: byCost,
                scrub: sel,
                onScrub: cubit.scrubTo,
                semanticsLabel: tr.xrChartSemantics(
                  '$valueText $unit, $caption',
                ),
                labels: ExpiryChartLabels(
                  earlier: tr.xrEarlier,
                  today: tr.xrToday,
                  end: tr.xrPlusDays('${range.days}'),
                  max: compactNumber(maxV),
                ),
              ),
              Wrap(
                spacing: ds.space.sm,
                runSpacing: ds.space.xs2,
                children: [
                  _Legend(
                    color: ds.color.systemNegativeForegroundPrimary,
                    label: tr.xrLegendExpired,
                  ),
                  _Legend(
                    color: ds.color.systemWarningForegroundPrimary,
                    label: tr.xrLegendWeek,
                  ),
                  _Legend(
                    color: ds.brand.brandBackgroundPrimary.withValues(
                      alpha: DsOpacity.o60,
                    ),
                    label: tr.xrLegendLater,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: ds.space.xs2,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(ds.radius.xs),
          ),
          child: SizedBox.square(dimension: ds.space.xs),
        ),
        DsText.caption1(label, color: ds.color.globalForegroundSecondary),
      ],
    );
  }
}

/// Under the chart: the batches of the bar under the finger.
class _ScrubList extends StatelessWidget {
  const _ScrubList({required this.ctx});

  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.scrub != c.scrub || p.scrubData != c.scrubData,
      builder: (context, s) {
        final cubit = context.read<ExpiryReportCubit>();
        if (s.scrub == null) {
          return Padding(
            padding: EdgeInsets.only(top: ds.space.xs),
            child: DsText.footnote(
              tr.xrScrubHint,
              align: TextAlign.center,
              color: ds.color.globalForegroundTertiary,
            ),
          );
        }
        final rows = cubit.scrubBatches;
        if (rows.isEmpty) {
          return Padding(
            padding: EdgeInsets.only(top: ds.space.xs),
            child: DsText.footnote(
              tr.xrNoBatchesBar,
              align: TextAlign.center,
              color: ds.color.globalForegroundTertiary,
            ),
          );
        }
        final now = ctx.now();
        return Padding(
          padding: EdgeInsets.only(top: ds.space.xs),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(ds.radius.md),
            child: Column(
              children: [
                for (final r in rows)
                  ExpiryBatchTile(
                    key: ValueKey('scrub-${r.id}'),
                    row: r,
                    today: now,
                    showCost: ctx.showCost,
                    currency: ctx.currency,
                    onTap: () => openProductDetail(context, r.product),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TipsCard extends StatelessWidget {
  const _TipsCard({required this.ctx});

  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data,
      builder: (context, s) {
        final tips = context.read<ExpiryReportCubit>().tips;
        return _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ds.space.sm,
            children: [
              _CardTitle(tr.xrWhatFirst),
              if (tips.isEmpty)
                DsText.subheadline(
                  tr.xrTipsNone,
                  color: ds.color.globalForegroundSecondary,
                ),
              for (final tip in tips) _Tip(tip: tip, ctx: ctx),
            ],
          ),
        );
      },
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.tip, required this.ctx});

  final ExpiryTip tip;
  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final remove = tip.kind == ExpiryTipKind.removeExpired;
    final f = tip.forecast;
    final String title;
    final String body;
    final String sub;
    if (remove) {
      title = tr.xrTipRemove('${tip.batches}');
      body = tr.xrTipRemoveBody;
      sub = ctx.showCost
          ? tr.xrUnitsCost(
              _qty(tip.units),
              '${expiryMoney(tip.cost)} ${ctx.currency}',
            )
          : tr.skUnits(_qty(tip.units));
    } else {
      final name = productDisplayName(context, f!.batch.product);
      title = tr.xrTipWont(name);
      body = f.noSales
          ? tr.xrTipWontNoSales(_qty(f.qty), '${f.daysLeft}')
          : tr.xrTipWontBody(
              _qty(f.qty),
              '${f.daysLeft}',
              _qty((f.perDay * 10).round() / 10),
            );
      sub = tr.xrTipWontLoss(_qty((f.willExpire * 10).round() / 10));
    }
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ds.space.sm,
      children: [
        DsBeautifulIcon(
          remove
              ? PhosphorIconsRegular.warningCircle
              : PhosphorIconsRegular.hourglass,
          tone: remove
              ? DsBeautifulIconTone.negative
              : DsBeautifulIconTone.warning,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DsText.headline(title),
              DsText.subheadline(body),
              DsText.footnote(sub, color: ds.color.globalForegroundTertiary),
            ],
          ),
        ),
        if (remove)
          DsIcon(
            PhosphorIconsRegular.caretRight,
            size: ds.space(16),
            color: ds.color.globalForegroundTertiary,
            mirrorInRtl: true,
          ),
      ],
    );
    if (!remove) return row;
    return DsPressable(
      onPressed: () => ctx.openBatches(BatchFilter.expired),
      child: row,
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.ctx});

  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data || p.range != c.range,
      builder: (context, s) {
        final cubit = context.read<ExpiryReportCubit>();
        final rows = cubit.categories;
        if (rows.isEmpty) return const SizedBox.shrink();
        double v(ExpiryCategoryRow r) => ctx.showCost ? r.cost : r.units;
        final other = cubit.otherCategories;
        var maxV = other;
        for (final r in rows) {
          if (v(r) > maxV) maxV = v(r);
        }
        final days = '${s.range.days}';
        return _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(
                tr.xrByCategory,
                sub: ctx.showCost
                    ? tr.xrCatSubCost(days)
                    : tr.xrCatSubUnits(days),
              ),
              for (final r in rows)
                _HBar(
                  label: (r.name == null || r.name!.trim().isEmpty)
                      ? tr.xrNoCategory
                      : r.name!,
                  value: v(r),
                  max: maxV,
                ),
              if (other > 0) _HBar(label: tr.xrOther, value: other, max: maxV),
            ],
          ),
        );
      },
    );
  }
}

class _HBar extends StatelessWidget {
  const _HBar({required this.label, required this.value, required this.max});

  final String label;
  final double value;
  final double max;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final f = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: EdgeInsets.only(top: ds.space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space.xs2,
        children: [
          Row(
            spacing: ds.space.xs,
            children: [
              Expanded(
                child: DsText.subheadline(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: DsText.headline(compactNumber(value)),
              ),
            ],
          ),
          Container(
            height: ds.space.xs,
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: ds.color.globalBackgroundMuted,
              borderRadius: BorderRadius.circular(ds.radius.xs),
            ),
            child: FractionallySizedBox(
              widthFactor: f,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ds.brand.brandBackgroundPrimary,
                  borderRadius: BorderRadius.circular(ds.radius.xs),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastCard extends StatelessWidget {
  const _ForecastCard({required this.ctx});

  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data,
      builder: (context, s) {
        final all = [...context.read<ExpiryReportCubit>().forecast]
          ..sort((a, b) => b.willExpire.compareTo(a.willExpire));
        final rows = all.take(6).toList();
        return _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ds.space.xs,
            children: [
              _CardTitle(tr.xrForecastTitle, sub: tr.xrForecastSub),
              if (rows.isEmpty)
                DsText.subheadline(
                  tr.xrForecastEmpty,
                  color: ds.color.globalForegroundSecondary,
                ),
              for (final r in rows) _ForecastTile(row: r),
            ],
          ),
        );
      },
    );
  }
}

class _ForecastTile extends StatelessWidget {
  const _ForecastTile({required this.row});

  final ForecastRow row;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final qty = row.qty <= 0 ? 1.0 : row.qty;
    final sellFlex = (row.willSell / qty * 1000).round().clamp(0, 1000);
    final loseFlex = 1000 - sellFlex;
    final loses = row.willExpire > 0.0001;
    final note = row.noSales
        ? tr.xrNoSalesNote
        : !loses
        ? tr.xrAllWillSell
        : tr.xrWillSellExpire(
            _qty((row.willSell * 10).floor() / 10),
            _qty((row.willExpire * 10).ceil() / 10),
          );
    return Padding(
      padding: EdgeInsets.only(top: ds.space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space.xs2,
        children: [
          DsText.headline(
            productDisplayName(context, row.batch.product),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          DsText.subheadline(
            tr.xrForecastRow(_qty(row.qty), '${row.daysLeft}'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            color: ds.color.globalForegroundSecondary,
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(ds.radius.xs),
            child: SizedBox(
              height: ds.space.xs,
              child: ColoredBox(
                color: ds.color.globalBackgroundMuted,
                child: Row(
                  children: [
                    if (sellFlex > 0)
                      Expanded(
                        flex: sellFlex,
                        child: ColoredBox(
                          color: ds.brand.brandBackgroundPrimary,
                        ),
                      ),
                    if (loseFlex > 0 && loses)
                      Expanded(
                        flex: loseFlex,
                        child: ColoredBox(
                          color: ds.color.systemNegativeForegroundPrimary,
                        ),
                      )
                    else if (loseFlex > 0)
                      Spacer(flex: loseFlex),
                  ],
                ),
              ),
            ),
          ),
          DsText.footnote(
            note,
            color: loses
                ? ds.color.systemNegativeForegroundPrimary
                : ds.color.globalForegroundTertiary,
          ),
        ],
      ),
    );
  }
}
