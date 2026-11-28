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
import 'package:amana_pos/features/products/presentation/widgets/products_states.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/widgets/app_amount.dart';
import 'package:amana_pos/widgets/app_large_title.dart';
import 'package:amana_pos/widgets/app_segmented.dart';
import 'package:amana_pos/widgets/directional_icon.dart';
import 'package:amana_pos/widgets/pressable.dart';
import 'package:flutter/material.dart';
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
    final colors = context.appColors;
    final ctx = _Ctx(
      showCost: widget.showCost,
      currency: widget.currency,
      now: _now,
      openBatches: _openBatches,
    );
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              SettingsNavBar(
                backLabel: tr.navInventory,
                onBack: () => Navigator.of(context).maybePop(),
                trailing: BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
                  buildWhen: (p, c) => p.status != c.status,
                  builder: (context, s) => ReportShareButton(
                    onTap: s.status == ExpiryReportStatus.ready
                        ? () => _share(context)
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
                  buildWhen: (p, c) => p.status != c.status,
                  builder: (context, s) {
                    if (s.status == ExpiryReportStatus.failed) {
                      return Padding(
                        padding: const EdgeInsets.all(AppDims.s4),
                        child: ProductsStateCard(
                          icon: PhosphorIconsRegular.wifiSlash,
                          tone: ProductsStateTone.danger,
                          title: tr.somethingWentWrong,
                          body: tr.pcErrorBody,
                          actionLabel: tr.retry,
                          onAction: _cubit.load,
                        ),
                      );
                    }
                    if (s.status == ExpiryReportStatus.loading) {
                      return Center(
                        child: CircularProgressIndicator(color: colors.primary),
                      );
                    }
                    return _Body(ctx: ctx);
                  },
                ),
              ),
            ],
          ),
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
    final tr = context.tr;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDims.s4,
        0,
        AppDims.s4,
        MediaQuery.viewPaddingOf(context).bottom + AppDims.s6,
      ),
      children: [
        AppLargeTitle(title: tr.xrTitle),
        _Headline(ctx: ctx),
        const SizedBox(height: AppDims.s3),
        const _RangeControl(),
        const SizedBox(height: AppDims.s3),
        _ChartCard(ctx: ctx),
        _ScrubList(ctx: ctx),
        const SizedBox(height: AppDims.s3),
        _TipsCard(ctx: ctx),
        const SizedBox(height: AppDims.s3),
        _CategoryCard(ctx: ctx),
        const SizedBox(height: AppDims.s3),
        _ForecastCard(ctx: ctx),
        const SizedBox(height: AppDims.s3),
        _SeeAll(onTap: () => ctx.openBatches(BatchFilter.all)),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDims.s4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: child,
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title, {this.sub});

  final String title;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDims.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: text.titleSmall!.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
            ),
          ),
          if (sub != null)
            Text(
              sub!,
              style: text.bodySmall!.copyWith(color: colors.textSecondary),
            ),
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data,
      builder: (context, s) {
        final h = context.read<ExpiryReportCubit>().headline;
        final none = h.weekBatches == 0 && h.expiredBatches == 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr.xrHeadlineWeek,
              style: text.bodyMedium!.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: 2),
            AppAmount(
              value: ctx.showCost ? expiryMoney(h.weekCost) : _qty(h.weekUnits),
              unit: ctx.showCost
                  ? '${ctx.currency} · ${tr.xrAtCost}'
                  : tr.xrUnitsWord,
              textAlign: TextAlign.start,
              unitColor: colors.textHint,
              style: text.displayMedium!.copyWith(
                fontSize: 32,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            if (none)
              Text(
                tr.xrNothingWeek,
                style: text.bodyMedium!.copyWith(color: colors.textSecondary),
              )
            else
              Text.rich(
                TextSpan(
                  children: [
                    if (h.weekBatches > 0)
                      TextSpan(
                        text:
                            '${tr.xrBatchesUnits('${h.weekBatches}', _qty(h.weekUnits))} ',
                      ),
                    if (h.expiredBatches > 0)
                      TextSpan(
                        text: tr.xrExpiredSummary(
                          '${h.expiredBatches}',
                          _qty(h.expiredUnits),
                        ),
                        style: TextStyle(
                          color: colors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                style: text.bodyMedium!.copyWith(color: colors.textPrimary),
              ),
          ],
        );
      },
    );
  }
}

class _RangeControl extends StatelessWidget {
  const _RangeControl();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocSelector<ExpiryReportCubit, ExpiryReportState, ExpiryRange>(
      selector: (s) => s.range,
      builder: (context, range) => AppSegmented<ExpiryRange>(
        selected: range,
        onChanged: context.read<ExpiryReportCubit>().setRange,
        segments: [
          AppSegment(value: ExpiryRange.twoWeeks, label: tr.xrRange14),
          AppSegment(value: ExpiryRange.month, label: tr.xrRange30),
          AppSegment(value: ExpiryRange.quarter, label: tr.xrRange90),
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) =>
          p.data != c.data || p.scrub != c.scrub || p.range != c.range,
      builder: (context, s) {
        final cubit = context.read<ExpiryReportCubit>();
        final data = cubit.chart;
        if (data == null || data.range != s.range) {
          return const SizedBox(height: 230);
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
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  AppAmount(
                    value: valueText,
                    unit: unit,
                    unitColor: colors.textHint,
                    style: text.titleLarge!.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppDims.s2),
                  Expanded(
                    child: Text(
                      caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: text.bodySmall!.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDims.s2),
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
              const SizedBox(height: AppDims.s2),
              Wrap(
                spacing: AppDims.s3,
                runSpacing: 4,
                children: [
                  _Legend(color: colors.danger, label: tr.xrLegendExpired),
                  _Legend(color: colors.warning, label: tr.xrLegendWeek),
                  _Legend(
                    color: colors.primary.withValues(alpha: 0.6),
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
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall!.copyWith(color: colors.textSecondary),
        ),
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.scrub != c.scrub || p.scrubData != c.scrubData,
      builder: (context, s) {
        final cubit = context.read<ExpiryReportCubit>();
        if (s.scrub == null) {
          return Padding(
            padding: const EdgeInsets.only(top: AppDims.s2),
            child: Text(
              tr.xrScrubHint,
              textAlign: TextAlign.center,
              style: text.bodySmall!.copyWith(color: colors.textHint),
            ),
          );
        }
        final rows = cubit.scrubBatches;
        if (rows.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: AppDims.s2),
            child: Text(
              tr.xrNoBatchesBar,
              textAlign: TextAlign.center,
              style: text.bodySmall!.copyWith(color: colors.textHint),
            ),
          );
        }
        final now = ctx.now();
        return Padding(
          padding: const EdgeInsets.only(top: AppDims.s2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data,
      builder: (context, s) {
        final tips = context.read<ExpiryReportCubit>().tips;
        return _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(tr.xrWhatFirst),
              if (tips.isEmpty)
                Text(
                  tr.xrTipsNone,
                  style: text.bodyMedium!.copyWith(color: colors.textSecondary),
                ),
              for (var i = 0; i < tips.length; i++)
                _Tip(tip: tips[i], ctx: ctx, last: i == tips.length - 1),
            ],
          ),
        );
      },
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.tip, required this.ctx, required this.last});

  final ExpiryTip tip;
  final _Ctx ctx;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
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
    final bg = remove ? colors.dangerContainer : colors.warningContainer;
    final fg = remove ? colors.danger : colors.warning;
    final row = Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : AppDims.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              remove
                  ? PhosphorIconsRegular.warningCircle
                  : PhosphorIconsRegular.hourglass,
              size: 18,
              color: fg,
            ),
          ),
          const SizedBox(width: AppDims.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$title ',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: body),
                    ],
                  ),
                  style: text.bodyMedium!.copyWith(color: colors.textPrimary),
                ),
                Text(
                  sub,
                  style: text.bodySmall!.copyWith(color: colors.textHint),
                ),
              ],
            ),
          ),
          if (remove)
            DirectionalIcon(
              icon: PhosphorIconsRegular.caretRight,
              size: 16,
              color: colors.textHint,
            ),
        ],
      ),
    );
    if (!remove) return row;
    return Pressable(
      onTap: () => ctx.openBatches(BatchFilter.expired),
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final f = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium!.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(width: AppDims.s2),
              Text(
                compactNumber(value),
                textDirection: TextDirection.ltr,
                style: text.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            height: 8,
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: colors.chartTrack,
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              widthFactor: f,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(4),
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data,
      builder: (context, s) {
        final all = [...context.read<ExpiryReportCubit>().forecast]
          ..sort((a, b) => b.willExpire.compareTo(a.willExpire));
        final rows = all.take(6).toList();
        return _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(tr.xrForecastTitle, sub: tr.xrForecastSub),
              if (rows.isEmpty)
                Text(
                  tr.xrForecastEmpty,
                  style: text.bodyMedium!.copyWith(color: colors.textSecondary),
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final qty = row.qty <= 0 ? 1.0 : row.qty;
    final sellFlex = (row.willSell / qty * 1000).round().clamp(0, 1000);
    final loseFlex = 1000 - sellFlex;
    final note = row.noSales
        ? tr.xrNoSalesNote
        : row.willExpire <= 0.0001
        ? tr.xrAllWillSell
        : tr.xrWillSellExpire(
            _qty((row.willSell * 10).floor() / 10),
            _qty((row.willExpire * 10).ceil() / 10),
          );
    return Padding(
      padding: const EdgeInsets.only(top: AppDims.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: productDisplayName(context, row.batch.product),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text:
                      ' · ${tr.xrForecastRow(_qty(row.qty), '${row.daysLeft}')}',
                ),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium!.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: ColoredBox(
                color: colors.chartTrack,
                child: Row(
                  children: [
                    if (sellFlex > 0)
                      Expanded(
                        flex: sellFlex,
                        child: ColoredBox(color: colors.primary),
                      ),
                    if (loseFlex > 0)
                      Expanded(
                        flex: loseFlex,
                        child: ColoredBox(
                          color: row.willExpire > 0.0001
                              ? colors.danger.withValues(alpha: 0.85)
                              : Colors.transparent,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            note,
            style: text.bodySmall!.copyWith(
              color: row.willExpire > 0.0001 ? colors.danger : colors.textHint,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeeAll extends StatelessWidget {
  const _SeeAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final colors = context.appColors;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppDims.s3,
          horizontal: 2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                tr.xrSeeAll,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
            ),
            DirectionalIcon(
              icon: PhosphorIconsRegular.caretRight,
              size: 16,
              color: colors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
