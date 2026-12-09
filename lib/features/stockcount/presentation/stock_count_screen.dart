import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/core/sync/decimal3.dart';
import 'package:amana_pos/features/approval/presentation/owner_approval_sheet.dart';
import 'package:amana_pos/features/inventory/data/local/stock_list_store.dart';
import 'package:amana_pos/features/reports_share/report_share_sheet.dart';
import 'package:amana_pos/features/reports_share/widgets/report_widgets.dart'
    show ReportShareButton;
import 'package:amana_pos/features/stockcount/presentation/bloc/stock_count_cubit.dart';
import 'package:amana_pos/features/stockcount/presentation/stock_count_share_doc.dart';
import 'package:amana_pos/features/inventory/domain/stock_service.dart';
import 'package:amana_pos/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/theme/app_spacing.dart';
import 'package:amana_pos/theme/app_theme_colors.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:amana_pos/widgets/app_button.dart';
import 'package:amana_pos/widgets/app_confirm_sheet.dart';
import 'package:amana_pos/widgets/app_filter_chip.dart';
import 'package:amana_pos/widgets/app_floating_header.dart';
import 'package:amana_pos/widgets/app_large_title.dart';
import 'package:amana_pos/widgets/app_nav_bar_overlay.dart';
import 'package:amana_pos/widgets/app_search_field.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Count what is on the shelf; the app works out the differences. Nothing is
/// written until Apply, then every difference is one stock adjustment, all
/// together or none. No draft: leaving asks first.
class StockCountScreen extends StatefulWidget {
  const StockCountScreen({
    super.key,
    required this.shopId,
    this.store,
    this.service,
  });

  final String shopId;
  final StockListStore? store;
  final StockService? service;

  @override
  State<StockCountScreen> createState() => _StockCountScreenState();
}

class _StockCountScreenState extends State<StockCountScreen> {
  static const double _extent = 76;

  final _search = TextEditingController();
  late final StockCountCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = StockCountCubit(
      store: widget.store ?? getIt<StockListStore>(),
      service: () => widget.service ?? getIt<StockService>(),
      shopId: widget.shopId,
    );
  }

  @override
  void dispose() {
    _cubit.close();
    _search.dispose();
    super.dispose();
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

  Future<bool> _confirmLeave() async {
    if (!_cubit.state.dirty) return true;
    final tr = context.tr;
    return showAppConfirmSheet(
      context,
      title: tr.scDiscardTitle,
      message: tr.scDiscardBody,
      confirmLabel: tr.scDiscard,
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
    var added = BigInt.zero;
    var taken = BigInt.zero;
    for (final r in changing) {
      final d = r.diff!;
      if (d.isNegative) {
        taken += d.abs();
      } else {
        added += d;
      }
    }
    final ok = await showAppConfirmSheet(
      context,
      title: tr.scConfirmTitle,
      message:
          '${tr.scConfirmBody}\n\n'
          '${tr.scProducts}: ${changing.length}\n'
          '${tr.scAdded}: +${Decimal3.format(added)}\n'
          '${tr.scTakenOff}: −${Decimal3.format(taken)}',
      confirmLabel: changing.length == 1
          ? tr.scApplyOne
          : tr.scApply('${changing.length}'),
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
    final colors = context.appColors;
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium!.copyWith(color: colors.textSecondary),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, StockCountState s) {
    final tr = context.tr;
    if (s.fromEntries) {
      final list = _cubit.entryList;
      if (list.isEmpty) return _empty(context, tr.skCountNone);
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
        sliver: SliverFixedExtentList.builder(
          itemExtent: _extent,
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
      padding: const EdgeInsets.symmetric(horizontal: AppDims.s4),
      sliver: SliverFixedExtentList.builder(
        itemExtent: _extent,
        itemCount: _cubit.windowReady ? _cubit.windowCount : 6,
        itemBuilder: (_, i) {
          final row = _cubit.windowItem(i);
          if (row == null) return const SizedBox(height: _extent);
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;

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
          child: Scaffold(
            backgroundColor: colors.background,
            body: Column(
              children: [
                Expanded(
                  child: AppNavBarOverlay(
                    navBar: SettingsNavBar(
                      backLabel: tr.cancel,
                      onBack: () async {
                        final nav = Navigator.of(context);
                        if (await _confirmLeave()) nav.pop();
                      },
                      trailing:
                          BlocSelector<StockCountCubit, StockCountState, int>(
                            selector: (s) => s.changing,
                            builder: (context, changing) => ReportShareButton(
                              onTap: changing > 0
                                  ? () => _share(context)
                                  : null,
                            ),
                          ),
                    ),
                    // The title scrolls away; search + chips hide on scroll
                    // down and return on any scroll up. The Apply bar stays.
                    child: NavBarScrollInset(
                      child: CustomScrollView(
                        clipBehavior: Clip.none,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDims.s4,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: AppLargeTitle(title: tr.scTitle),
                            ),
                          ),
                          SliverPersistentHeader(
                            pinned: false,
                            floating: true,
                            delegate: AppFloatingHeaderDelegate(
                              background: colors.background,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppDims.s4,
                                  0,
                                  AppDims.s4,
                                  AppDims.s2,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppSearchField(
                                      controller: _search,
                                      hint: tr.pcSearchHint,
                                      debounce: const Duration(
                                        milliseconds: 250,
                                      ),
                                      onChanged: _cubit.setQuery,
                                      onSubmitted: _onSubmit,
                                    ),
                                    const SizedBox(height: AppDims.s3),
                                    const _Chips(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SliverToBoxAdapter(
                            child:
                                BlocSelector<
                                  StockCountCubit,
                                  StockCountState,
                                  String?
                                >(
                                  selector: (s) => s.message,
                                  builder: (context, message) => message == null
                                      ? const SizedBox.shrink()
                                      : Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            AppDims.s4,
                                            0,
                                            AppDims.s4,
                                            AppDims.s2,
                                          ),
                                          child: Text(
                                            message,
                                            style: text.bodyMedium!.copyWith(
                                              color: colors.danger,
                                            ),
                                          ),
                                        ),
                                ),
                          ),
                          BlocBuilder<StockCountCubit, StockCountState>(
                            buildWhen: (p, c) =>
                                p.listVersion != c.listVersion ||
                                p.filter != c.filter ||
                                p.query != c.query,
                            builder: _list,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _ApplyBar(onApply: _apply),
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
        const gap = SizedBox(width: AppDims.s2);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              AppFilterChip(
                label: tr.skAll,
                selected: s.filter == CountFilter.all,
                onTap: () => cubit.setFilter(CountFilter.all),
              ),
              gap,
              AppFilterChip(
                label: tr.skFilterCounted,
                selected: s.filter == CountFilter.counted,
                count: s.counted,
                onTap: () => cubit.setFilter(CountFilter.counted),
              ),
              gap,
              AppFilterChip(
                label: tr.skFilterNotCounted,
                selected: s.filter == CountFilter.notCounted,
                onTap: () => cubit.setFilter(CountFilter.notCounted),
              ),
              gap,
              AppFilterChip(
                label: tr.skFilterDifferent,
                selected: s.filter == CountFilter.different,
                count: s.changing,
                tone: s.changing > 0
                    ? AppChipTone.warning
                    : AppChipTone.neutral,
                onTap: () => cubit.setFilter(CountFilter.different),
              ),
            ],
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
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppDims.s4,
            AppDims.s2,
            AppDims.s4,
            MediaQuery.viewPaddingOf(context).bottom + AppDims.s4,
          ),
          child: AppButton.wide(
            label: changing == 0
                ? tr.scApplyNone
                : changing == 1
                ? tr.scApplyOne
                : tr.scApply('$changing'),
            isLoading: busy,
            onPressed: changing > 0 && !s.anyInvalid && !busy ? onApply : null,
          ),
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
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      ),
      child: ValueListenableBuilder<CountEntry?>(
        valueListenable: _entry,
        builder: (context, e, _) {
          final d = e?.diff;
          String note;
          Color noteColor;
          if (e != null && e.invalid) {
            note = tr.scErrNegative;
            noteColor = colors.danger;
          } else if (d == null) {
            note = tr.scNotCounted;
            noteColor = colors.textHint;
          } else if (d == BigInt.zero) {
            note = tr.scMatches;
            noteColor = colors.success;
          } else {
            note = '${d.isNegative ? '−' : '+'}${Decimal3.format(d.abs())}';
            noteColor = d.isNegative ? colors.danger : colors.warning;
          }
          final system = e?.system ?? widget.row.units;

          return Container(
            margin: const EdgeInsets.only(bottom: AppDims.s2),
            padding: const EdgeInsets.symmetric(horizontal: AppDims.s3),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppDims.s3),
              border: Border.all(
                color: (e?.invalid ?? false) ? colors.danger : colors.border,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.row.product.name ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyLarge!.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        note,
                        textDirection: TextDirection.ltr,
                        style: text.bodySmall!.copyWith(
                          color: noteColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      tr.scSystem,
                      style: text.labelSmall!.copyWith(color: colors.textHint),
                    ),
                    Text(
                      Decimal3.format(system),
                      textDirection: TextDirection.ltr,
                      style: text.bodyMedium,
                    ),
                  ],
                ),
                const SizedBox(width: AppDims.s3),
                SizedBox(
                  width: 84,
                  child: TextField(
                    controller: _ctrl,
                    onChanged: widget.onChanged,
                    textAlign: TextAlign.end,
                    textDirection: TextDirection.ltr,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: tr.scCountedCol,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppDims.s2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
