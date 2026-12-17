import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/sync/decimal3.dart';
import 'package:amana_pos/features/approval/presentation/owner_approval_sheet.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/features/inventory/presentation/widgets/stock_widgets.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_format.dart';
import 'package:amana_pos/features/stockcount/data/stock_count_draft_store.dart';
import 'package:amana_pos/features/products/presentation/widgets/product_row.dart';
import 'package:amana_pos/features/reports_share/report_share_sheet.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart'
    show ReportShareButton;
import 'package:amana_pos/features/stockcount/presentation/bloc/stock_count_cubit.dart';
import 'package:amana_pos/features/stockcount/presentation/stock_count_share_doc.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/content_direction.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'dart:async' show Timer;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Count what is on the shelf; the app works out the differences. Nothing is
/// written until Apply, then every difference is one stock adjustment, all
/// together or none. An unfinished count is kept as a draft on this phone
/// (per user and shop): leaving never loses it, and it can be resumed later.
class StockCountScreen extends StatefulWidget {
  const StockCountScreen({
    super.key,
    required this.shopId,
    this.store,
    this.service,
    this.drafts,
  });

  final String shopId;
  final StockListStore? store;
  final StockService? service;
  final StockCountDraftStore? drafts;

  @override
  State<StockCountScreen> createState() => _StockCountScreenState();
}

class _StockCountScreenState extends State<StockCountScreen> {
  static const double _maxTextScale = 1.3;

  final _search = TextEditingController();
  late final StockCountCubit _cubit;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _cubit = StockCountCubit(
      store: widget.store ?? getIt<StockListStore>(),
      service: () => widget.service ?? getIt<StockService>(),
      shopId: widget.shopId,
      drafts: widget.drafts ?? StockCountDraftStore(),
      draftScope: _draftScope(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerResume());
  }

  /// user + business + shop: another account never sees this draft.
  String? _draftScope() {
    try {
      final a = context.read<AuthBloc>().state;
      final user = a.profile?.id;
      final business = a.defaultBusiness?.id;
      if (user == null || user.isEmpty) return null;
      return '$user:${business ?? '-'}:${widget.shopId}';
    } catch (_) {
      return null;
    }
  }

  Future<void> _offerResume() async {
    final draft = await _cubit.peekDraft();
    if (draft == null || !mounted || _cubit.isClosed) return;
    final tr = context.tr;
    final resume = await showDsConfirmSheet(
      context,
      title: tr.scResumeTitle,
      message: tr.scResumeBody(draft.counted),
      confirmLabel: tr.scResume,
      cancelLabel: tr.scStartOver,
    );
    if (!mounted) return;
    if (!resume) {
      // A swipe-away looks like "start over" to the sheet: never delete on
      // that alone. Deleting needs its own explicit, destructive answer.
      final discard = await showDsConfirmSheet(
        context,
        title: tr.scDiscardSavedTitle,
        message: tr.scDiscardSavedBody,
        confirmLabel: tr.scStartOver,
        cancelLabel: tr.scResume,
        isDestructive: true,
      );
      if (!mounted) return;
      if (discard) {
        await _cubit.discardDraft();
        return;
      }
    }
    final back = await _cubit.resumeDraft(draft);
    if (!mounted) return;
    final skipped = draft.counted - back;
    if (skipped > 0) {
      GlobalSnackBar.show(
        message: tr.scResumeSkipped('$skipped'),
        isInfo: true,
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cubit.close();
    _search.dispose();
    super.dispose();
  }

  /// The cubit gets the query after a short pause, not on each keystroke.
  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 250),
      () => _cubit.setQuery(q),
    );
  }

  /// A scan or Enter on an exact code counts one more of that product.
  Future<void> _onSubmit(String q) async {
    final errorText = context.tr.somethingWentWrong;
    await _cubit.submitCode(q, errorText: errorText);
    if (!mounted) return;
    // A found product returns to the full list; an unknown code stays typed.
    if (_cubit.state.query.isEmpty && _search.text.isNotEmpty) _search.clear();
  }

  /// Shares the variance as it is now (before Apply).
  Future<void> _share(BuildContext context) async {
    final differing = _cubit.differing;
    if (differing.isEmpty) return;
    final tr = context.tr;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    await shareReport(
      context,
      (name) => buildStockCountShareDoc(
        tr: tr,
        locale: locale,
        isRtl: rtl,
        businessName: name,
        differing: differing,
        now: getIt<BusinessClock>().toBusinessWallTime(
          getIt<BusinessClock>().now(),
        ),
      ),
    );
  }

  /// Leaving is safe: what was counted is saved as a draft (when this
  /// phone can keep one). Without a draft store the old warning stays.
  Future<bool> _confirmLeave() async {
    if (!_cubit.state.dirty) return true;
    final tr = context.tr;
    if (_cubit.keepsDraft) {
      GlobalSnackBar.show(message: tr.scDraftSaved, isInfo: true);
      return true;
    }
    return showDsConfirmSheet(
      context,
      title: tr.scDiscardTitle,
      message: tr.scDiscardBody,
      confirmLabel: tr.scDiscard,
      cancelLabel: tr.cancel,
      isDestructive: true,
    );
  }

  Future<void> _apply() async {
    final s = _cubit.state;
    if (s.applying) return;
    final tr = context.tr;
    final changing = _cubit.differing;
    if (changing.isEmpty || s.anyInvalid) return;
    _cubit.setApplying(true);
    var done = false;
    try {
      done = await _confirmAndApply(tr, changing);
    } finally {
      // Stays locked after a successful apply: the screen is closing.
      if (!done && mounted) _cubit.setApplying(false);
    }
  }

  /// True when the count was applied.
  Future<bool> _confirmAndApply(
    AppLocalizations tr,
    List<CountEntry> changing,
  ) async {
    // Kilograms and pieces are not one total: count products, and add the
    // quantities up only inside one unit.
    var up = 0;
    var down = 0;
    final moved = changing.where((e) => e.moved).length;
    final byUnit = <String, (BigInt, BigInt)>{};
    for (final r in changing) {
      final d = r.diff!;
      final unit = unitLabel(context, r.row.product.unit) ?? tr.pcUnitsShort;
      final cur = byUnit[unit] ?? (BigInt.zero, BigInt.zero);
      if (d.isNegative) {
        down++;
        byUnit[unit] = (cur.$1, cur.$2 + d.abs());
      } else {
        up++;
        byUnit[unit] = (cur.$1 + d, cur.$2);
      }
    }
    final lines = [
      '${tr.scProducts}: ${changing.length}',
      '${tr.scIncreasing}: $up',
      '${tr.scDecreasing}: $down',
      '',
      '${tr.scByUnit}:',
      for (final e in byUnit.entries)
        '${e.key}: +${Decimal3.format(e.value.$1)}  −${Decimal3.format(e.value.$2)}',
    ];
    final ok = await showDsConfirmSheet(
      context,
      title: tr.scConfirmTitle,
      message:
          '${tr.scConfirmBody}\n\n${lines.join('\n')}'
          '${moved == 0 ? '' : '\n\n${tr.scMovedNote('$moved')}'}',
      confirmLabel: changing.length == 1
          ? tr.scApplyOne
          : tr.scApply('${changing.length}'),
      cancelLabel: tr.cancel,
    );
    if (!ok || !mounted) return false;
    if (!await ensureOwnerApproval(context, what: tr.oaWhatCount) || !mounted) {
      return false;
    }
    final out = await _cubit.save(errorText: tr.scErrSave);
    if (out == null || !mounted) return false;
    GlobalSnackBar.showSuccess(
      message:
          '${tr.scDoneTitle}. ${tr.scDoneBody('${out.changed}', '${out.matched}')}',
    );
    Navigator.of(context).pop(true);
    return true;
  }

  Widget _empty(BuildContext context, String text) {
    final ds = context.ds;
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: DsText.body(text, color: ds.color.globalForegroundSecondary),
      ),
    );
  }

  Widget _list(BuildContext context, StockCountState s) {
    final tr = context.tr;
    final ds = context.ds;
    final extent = stockRowExtent(context);
    if (s.fromEntries) {
      final list = _cubit.entryList;
      if (list.isEmpty) return _empty(context, tr.skCountNone);
      return SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: ds.space.md),
        sliver: DsSliverList.builder(
          hasBackground: true,
          hasDivider: true,
          itemExtent: extent,
          itemCount: list.length,
          itemBuilder: (_, i) => _CountTile(
            key: ValueKey(list[i].row.id),
            row: list[i].row,
            onChanged: (t) => _cubit.typed(list[i].row, t),
          ),
        ),
      );
    }
    if (!_cubit.hasWindow) return const SliverToBoxAdapter();
    if (_cubit.windowEmpty) {
      return _empty(
        context,
        s.query.isNotEmpty ? tr.skNoMatch : tr.skNoProducts,
      );
    }
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: ds.space.md),
      sliver: DsSliverList.builder(
        hasBackground: true,
        hasDivider: true,
        itemExtent: extent,
        itemCount: _cubit.windowReady ? _cubit.windowCount : 6,
        itemBuilder: (_, i) {
          final row = _cubit.windowItem(i);
          if (row == null) return const StockSkeletonRow();
          return _CountTile(
            key: ValueKey(row.id),
            row: row,
            onChanged: (t) => _cubit.typed(row, t),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return BlocProvider.value(
      value: _cubit,
      child: BlocSelector<StockCountCubit, StockCountState, bool>(
        selector: (s) => s.dirty,
        builder: (context, dirty) => PopScope(
          canPop: !dirty,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final nav = Navigator.of(context);
            if (await _confirmLeave()) nav.pop();
          },
          child: DsPage.pushed(
            title: tr.scTitle,
            showTitle: false,
            trailing: BlocSelector<StockCountCubit, StockCountState, int>(
              selector: (s) => s.changing,
              builder: (context, changing) => ReportShareButton(
                onTap: changing > 0 ? () => _share(context) : null,
              ),
            ),
            dock: DsDock(child: _ApplyBar(onApply: _apply)),
            child: CustomScrollView(
              clipBehavior: Clip.none,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    ds.space.md,
                    DsPage.contentTop(context),
                    ds.space.md,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: DsLargeTitle(title: tr.scTitle),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: ds.space.md),
                  sliver: SliverToBoxAdapter(
                    child: DsSearchField(
                      controller: _search,
                      placeholder: tr.pcSearchHint,
                      onChanged: _onChanged,
                      onSubmitted: _onSubmit,
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: _Chips()),
                const SliverToBoxAdapter(child: _Progress()),
                SliverToBoxAdapter(
                  child:
                      BlocSelector<StockCountCubit, StockCountState, String?>(
                        selector: (s) => s.message,
                        builder: (context, message) => message == null
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: EdgeInsets.fromLTRB(
                                  ds.space.md,
                                  0,
                                  ds.space.md,
                                  ds.space.xs,
                                ),
                                child: DsText.callout(
                                  message,
                                  color:
                                      ds.color.systemNegativeForegroundPrimary,
                                ),
                              ),
                      ),
                ),
                // Rows cap the text size; their height follows the same cap.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: _maxTextScale,
                  child: BlocBuilder<StockCountCubit, StockCountState>(
                    buildWhen: (p, c) =>
                        p.listVersion != c.listVersion ||
                        p.filter != c.filter ||
                        p.query != c.query,
                    builder: _list,
                  ),
                ),
                // The list runs under the dock; this lets its last row out.
                SliverToBoxAdapter(
                  child: Builder(
                    builder: (context) => SizedBox(
                      height:
                          MediaQuery.paddingOf(context).bottom + ds.space.xs,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocBuilder<StockCountCubit, StockCountState>(
      buildWhen: (p, c) =>
          p.filter != c.filter ||
          p.counted != c.counted ||
          p.changing != c.changing,
      builder: (context, s) {
        final cubit = context.read<StockCountCubit>();
        final gap = DsGap.h(context.ds.space.sm);
        String withCount(String l, int n) => n > 0 ? '$l · $n' : l;
        final ds = context.ds;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: ds.space.md,
            vertical: ds.space.xs,
          ),
          child: Row(
            children: [
              DsChip.common(
                tr.skAll,
                selected: s.filter == CountFilter.all,
                onTap: () => cubit.setFilter(CountFilter.all),
              ),
              gap,
              DsChip.common(
                withCount(tr.skFilterCounted, s.counted),
                selected: s.filter == CountFilter.counted,
                onTap: () => cubit.setFilter(CountFilter.counted),
              ),
              gap,
              DsChip.common(
                tr.skFilterNotCounted,
                selected: s.filter == CountFilter.notCounted,
                onTap: () => cubit.setFilter(CountFilter.notCounted),
              ),
              gap,
              DsChip.common(
                withCount(tr.skFilterDifferent, s.changing),
                selected: s.filter == CountFilter.different,
                onTap: () => cubit.setFilter(CountFilter.different),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "12 of 1,705 counted · 3 differ": where the count stands, whatever the
/// filter or search shows.
class _Progress extends StatelessWidget {
  const _Progress();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return BlocBuilder<StockCountCubit, StockCountState>(
      buildWhen: (p, c) =>
          p.counted != c.counted ||
          p.changing != c.changing ||
          p.invalid != c.invalid ||
          p.total != c.total,
      builder: (context, s) {
        if (s.total == 0 && s.counted == 0) return const SizedBox.shrink();
        final parts = [
          tr.scProgress('${s.counted}', '${s.total}'),
          if (s.changing > 0) tr.scProgressDiff('${s.changing}'),
          if (s.invalid > 0) tr.scProgressInvalid('${s.invalid}'),
        ];
        return Padding(
          padding: EdgeInsets.fromLTRB(
            ds.space.md,
            ds.space.xs,
            ds.space.md,
            ds.space.xs,
          ),
          child: DsText.footnote(
            parts.join(' · '),
            color: s.invalid > 0
                ? ds.color.systemNegativeForegroundPrimary
                : ds.color.globalForegroundSecondary,
          ),
        );
      },
    );
  }
}

/// The totals bar: only this rebuilds while counts are typed.
class _ApplyBar extends StatelessWidget {
  const _ApplyBar({required this.onApply});

  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocBuilder<StockCountCubit, StockCountState>(
      buildWhen: (p, c) =>
          p.changing != c.changing ||
          p.invalid != c.invalid ||
          p.saving != c.saving ||
          p.applying != c.applying,
      builder: (context, s) {
        final changing = s.changing;
        final busy = s.saving || s.applying;
        return DsButton.primary(
          label: changing == 0
              ? tr.scApplyNone
              : changing == 1
              ? tr.scApplyOne
              : tr.scApply('$changing'),
          size: DsButtonSize.lg,
          isLoading: busy,
          // Opaque while off: rows scroll behind the button.
          isGreyWhenDisabled: true,
          onPressed: changing > 0 && !s.anyInvalid && !busy ? onApply : null,
        );
      },
    );
  }
}

/// One count line. Owns (and disposes) its text controller; rebuilds from
/// its own entry notifier only, so typing never rebuilds the list.
class _CountTile extends StatefulWidget {
  const _CountTile({super.key, required this.row, required this.onChanged});

  final StockRow row;
  final ValueChanged<String> onChanged;

  @override
  State<_CountTile> createState() => _CountTileState();
}

class _CountTileState extends State<_CountTile> {
  late final StockCountCubit _cubit;
  late final ValueListenable<CountEntry?> _entry;
  late final TextEditingController _ctrl;
  late final String _id;

  @override
  void initState() {
    super.initState();
    _cubit = context.read<StockCountCubit>();
    _id = widget.row.id;
    _entry = _cubit.watch(_id);
    _ctrl = TextEditingController(text: _entry.value?.text ?? '');
    _entry.addListener(_sync);
  }

  /// A scan changed the count from outside the field.
  void _sync() {
    final t = _entry.value?.text;
    if (t != null && t != _ctrl.text) _ctrl.text = t;
  }

  @override
  void dispose() {
    _entry.removeListener(_sync);
    _cubit.release(_id);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;

    return ValueListenableBuilder<CountEntry?>(
      valueListenable: _entry,
      builder: (context, e, _) {
        final d = e?.diff;
        String note;
        Color noteColor;
        if (e != null && e.invalid) {
          note = tr.scErrNegative;
          noteColor = ds.color.systemNegativeForegroundPrimary;
        } else if (d == null) {
          note = '';
          noteColor = ds.color.globalForegroundTertiary;
        } else if (d == BigInt.zero) {
          note = tr.scMatches;
          noteColor = ds.color.systemPositiveForegroundPrimary;
        } else {
          note = '${d.isNegative ? '−' : '+'}${Decimal3.format(d.abs())}';
          noteColor = d.isNegative
              ? ds.color.systemNegativeForegroundPrimary
              : ds.color.systemWarningForegroundPrimary;
        }
        final system = e?.system ?? widget.row.units;
        // Two "A4 paper" lines are told apart by this, on the line below.
        final identity = productIdentity(widget.row.product);
        // A plain count of pieces needs no unit; kg, L, packs do.
        final raw = widget.row.product.unit?.trim().toLowerCase();
        final unit = raw == 'pcs' ? null : unitLabel(context, raw);
        // Recorded stock moved since this was counted (a sale, a delivery).
        final now = e?.current ?? widget.row.units;
        final moved = e != null && now != e.system;

        return ColoredBox(
          color: ds.color.globalBackgroundElevated,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: ds.space.md),
            child: Row(
              spacing: ds.space.sm,
              children: [
                ProductThumb(
                  product: widget.row.product,
                  size: ds.space(36),
                  radius: ds.radius.sm,
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: ds.space.xs,
                        children: [
                          Flexible(
                            flex: 3,
                            child: Directionality(
                              textDirection: (widget.row.product.name ?? '')
                                  .contentDirection,
                              child: DsText.body(
                                widget.row.product.name ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        spacing: ds.space.xs,
                        children: [
                          Flexible(
                            flex: 4,
                            child: DsText.footnote(
                              '${identity == null ? '' : '$identity · '}${tr.scSystem} ${Decimal3.format(system)}'
                              '${unit == null ? '' : ' $unit'}'
                              '${moved ? ' (${tr.scStockMoved(Decimal3.format(now))})' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              color: ds.color.globalForegroundTertiary,
                            ),
                          ),
                          // Nothing to say until something is typed.
                          if (e != null && (e.invalid || d != null))
                            Flexible(
                              child: Directionality(
                                textDirection: e.invalid
                                    ? Directionality.of(context)
                                    : TextDirection.ltr,
                                child: DsText.footnote(
                                  note,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  color: noteColor,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                DsNumberField(
                  controller: _ctrl,
                  onChanged: widget.onChanged,
                  placeholder: tr.scQtyHint,
                  semanticLabel:
                      '${tr.scCountedCol} ${widget.row.product.name ?? ''}',
                  hasError: e?.invalid ?? false,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
