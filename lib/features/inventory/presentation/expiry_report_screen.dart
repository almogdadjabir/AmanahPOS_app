import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/utilities/currency_label.dart';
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
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Opens the Expiry report for [shopId]. Costs are shown only to people who
/// may see them (owner, manager); a cashier sees units and days.
Future<void> openExpiryReport(BuildContext context, {required String shopId}) {
  final showCost = context.read<AuthBloc>().state.permissions.canSeeCost;
  var currency = '';
  try {
    currency =
        context.read<DashboardSummaryBloc>().state.summary?.currency ?? '';
  } catch (_) {
    // The summary bloc is not above this route: the default currency.
  }
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ExpiryReportScreen(
        shopId: shopId,
        showCost: showCost,
        currency: currencyLabel(context.tr, currency),
      ),
    ),
  );
}

/// The Expiry report: one total, a chart to scrub, one list of what to do
/// first, where the money is. Every number is an indexed SQL answer.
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

  DateTime _now() => (widget.clock ?? businessWallNow)();

  void _openBatches({String? productId, String? productName}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExpiryBatchesScreen(
          shopId: widget.shopId,
          showCost: widget.showCost,
          currency: widget.currency,
          productId: productId,
          productName: productName,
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
  final void Function({String? productId, String? productName}) openBatches;
}

class _Body extends StatelessWidget {
  const _Body({required this.ctx});

  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return ListView(
      clipBehavior: Clip.none,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        ds.space.md,
        DsPage.contentTop(context) + ds.space.sm,
        ds.space.md,
        MediaQuery.viewPaddingOf(context).bottom + ds.space.xl,
      ),
      children: [
        const _RangeControl(),
        DsGap.v(ds.space.sm),
        _ChartCard(ctx: ctx),
        _DoFirst(ctx: ctx),
        _Categories(ctx: ctx),
        DsGap.v(ds.space.xl),
        _AllBatchesRow(ctx: ctx),
      ],
    );
  }
}

String _qty(double v) => formatQty(v);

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

/// One number over the chart. While a finger is on a bar the number and its
/// caption are that bar's; the card keeps its height.
class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.ctx});

  final _Ctx ctx;

  String _bucketLabel(
    BuildContext context,
    ExpiryReportCubit cubit,
    ExpiryRange range,
    int i,
  ) {
    if (i == 0) return context.tr.xrEarlier;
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
          return DsGap.v(ds.space(300));
        }
        final range = data.range;
        final byCost = ctx.showCost;
        String amount(double v) => byCost ? expiryMoney(v) : _qty(v);
        var maxV = 0.0;
        for (final b in data.buckets) {
          final v = byCost ? b.cost : b.units;
          if (v > maxV) maxV = v;
        }
        final sel = s.scrub;
        final String value;
        final String caption;
        if (sel != null && sel < data.buckets.length) {
          final b = data.buckets[sel];
          value = amount(byCost ? b.cost : b.units);
          caption =
              '${_bucketLabel(context, cubit, range, sel)} · ${tr.xrBatchesCount(b.batches)}';
        } else {
          value = amount(cubit.ahead);
          final title = tr.xrExpiringTitle('${range.days}');
          caption = byCost ? '$title · ${tr.xrAtCost}' : title;
        }
        final unit = byCost ? ctx.currency : tr.xrUnitsWord;
        final h = cubit.headline;
        final week = byCost ? h.weekCost : h.weekUnits;
        return DsSurface(
          level: DsSurfaceLevel.elevated,
          padding: EdgeInsets.all(ds.space.md),
          radius: DsRadius.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DsText.footnote(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                color: ds.color.globalForegroundSecondary,
              ),
              DsAmount(
                value: value,
                unit: unit,
                size: DsAmountSize.title1,
                align: DsAmountAlign.start,
                unitColor: ds.color.globalForegroundTertiary,
              ),
              Visibility(
                visible: sel == null,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: DsText.footnote(
                  week > 0 ? tr.xrWeekPart(amount(week)) : tr.xrNothingWeek,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  color: week > 0
                      ? ds.color.systemWarningForegroundPrimary
                      : ds.color.globalForegroundTertiary,
                ),
              ),
              DsGap.v(ds.space.sm),
              ExpiryChartView(
                data: data,
                byCost: byCost,
                scrub: sel,
                onScrub: cubit.scrubTo,
                semanticsLabel: tr.xrChartSemantics('$value $unit, $caption'),
                labels: ExpiryChartLabels(
                  earlier: tr.xrEarlier,
                  today: tr.xrToday,
                  end: tr.xrPlusDays('${range.days}'),
                  max: compactNumber(maxV),
                ),
              ),
              DsGap.v(ds.space.xs),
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
                    label: tr.xrFilterWeek,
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

/// A small round mark. Colour means urgency, nothing else.
class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: context.ds.space.xs,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    ),
  );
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
        _Dot(color),
        DsText.caption1(label, color: ds.color.globalForegroundSecondary),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        ds.space.xs2,
        ds.space.xl,
        ds.space.xs2,
        ds.space.xs,
      ),
      child: Wrap(
        spacing: ds.space.xs,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          DsText.headline(title),
          if (note != null)
            DsText.footnote(note!, color: ds.color.globalForegroundSecondary),
        ],
      ),
    );
  }
}

/// A row's end: a value over its small caption, then the chevron.
class _End extends StatelessWidget {
  const _End({this.value, this.caption});

  final String? value;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: ds.space.xs,
      children: [
        if (value != null)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ds.space(120)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: DsText.headline(value!, maxLines: 1),
                ),
                if (caption != null)
                  DsText.caption1(
                    caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    color: ds.color.globalForegroundTertiary,
                  ),
              ],
            ),
          ),
        DsIcon(
          PhosphorIconsRegular.caretRight,
          size: ds.space.md,
          color: ds.color.globalForegroundTertiary,
          mirrorInRtl: true,
        ),
      ],
    );
  }
}

/// A title over one secondary line.
class _Lines extends StatelessWidget {
  const _Lines(this.title, this.sub);

  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DsText.body(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        DsText.footnote(
          sub,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          color: ds.color.globalForegroundSecondary,
        ),
      ],
    );
  }
}

/// One list of actions: take the expired off the shelf, then what will not
/// sell in time.
class _DoFirst extends StatefulWidget {
  const _DoFirst({required this.ctx});

  final _Ctx ctx;

  @override
  State<_DoFirst> createState() => _DoFirstState();
}

class _DoFirstState extends State<_DoFirst> {
  static const int _short = 3;
  bool _all = false;

  Widget _row(BuildContext context, ExpiryTip tip) {
    final tr = context.tr;
    final ds = context.ds;
    final ctx = widget.ctx;
    final f = tip.forecast;
    if (f == null) {
      return DsListItem(
        leading: _Dot(ds.color.systemNegativeForegroundPrimary),
        trailing: _End(
          value: ctx.showCost ? expiryMoney(tip.cost) : _qty(tip.units),
          caption: ctx.showCost ? ctx.currency : tr.xrUnitsWord,
        ),
        onTap: () => ctx.openBatches(),
        child: _Lines(tr.xrTipRemove(tip.batches), tr.xrRemoveWhy),
      );
    }
    final String sub;
    if (f.noSales) {
      sub = tr.xrLeftNoSales(f.daysLeft);
    } else {
      sub = tr.xrLeftSelling(f.daysLeft, _qty((f.perDay * 10).round() / 10));
    }
    return DsListItem(
      leading: _Dot(ds.color.systemWarningForegroundPrimary),
      trailing: _End(
        value: _qty((f.willExpire * 10).ceil() / 10),
        caption: tr.xrOfWillExpire(_qty(f.qty)),
      ),
      onTap: () => ctx.openBatches(
        productId: f.batch.product.id,
        productName: productDisplayName(context, f.batch.product),
      ),
      child: _Lines(productDisplayName(context, f.batch.product), sub),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data,
      builder: (context, s) {
        final tips = context.read<ExpiryReportCubit>().tips;
        final shown = _all ? tips : tips.take(_short).toList();
        final hidden = tips.length - shown.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionTitle(tr.xrDoFirst),
            DsList(
              hasBackground: true,
              hasDivider: true,
              children: [
                if (tips.isEmpty)
                  DsListItem(
                    child: DsText.subheadline(
                      tr.xrTipsNone,
                      color: ds.color.globalForegroundSecondary,
                    ),
                  ),
                for (final tip in shown) _row(context, tip),
                if (hidden > 0)
                  DsListItem(
                    minRowHeight: DsListItem.minHeight,
                    onTap: () => setState(() => _all = true),
                    child: Center(
                      child: DsText.callout(
                        tr.xrShowMore('$hidden'),
                        color: ds.brand.brandForegroundPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories({required this.ctx});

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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionTitle(
              tr.xrByCategory,
              note: tr.xrCatNext(
                '${s.range.days}',
                ctx.showCost ? ctx.currency : tr.xrUnitsWord,
              ),
            ),
            DsList(
              hasBackground: true,
              hasDivider: true,
              spacing: DsSpace.zero,
              children: [
                for (final r in rows)
                  _Bar(
                    label: (r.name == null || r.name!.trim().isEmpty)
                        ? tr.xrNoCategory
                        : r.name!,
                    value: v(r),
                    max: maxV,
                  ),
                if (other > 0) _Bar(label: tr.xrOther, value: other, max: maxV),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.label, required this.value, required this.max});

  final String label;
  final double value;
  final double max;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final f = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space.md,
        vertical: ds.space.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space.xs2,
        children: [
          Row(
            spacing: ds.space.xs,
            children: [
              Expanded(
                child: DsText.body(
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
          FractionallySizedBox(
            widthFactor: f,
            child: SizedBox(
              height: ds.space(3),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: ds.brand.brandBackgroundPrimary,
                  shape: DsShape.adaptive(
                    borderRadius: BorderRadius.circular(ds.radius.xs),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AllBatchesRow extends StatelessWidget {
  const _AllBatchesRow({required this.ctx});

  final _Ctx ctx;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocBuilder<ExpiryReportCubit, ExpiryReportState>(
      buildWhen: (p, c) => p.data != c.data,
      builder: (context, s) => DsList(
        hasBackground: true,
        children: [
          DsListItem(
            trailing: _End(
              value: '${context.read<ExpiryReportCubit>().counts.all}',
            ),
            onTap: () => ctx.openBatches(),
            child: DsText.body(tr.xrAllBatches),
          ),
        ],
      ),
    );
  }
}
