import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/reports_share/report_share_sheet.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/shift.dart';
import 'shift_action_sheet.dart';
import 'shift_format.dart';
import 'shift_share_doc.dart';
import 'shifts_cubit.dart';

/// Shifts: the open shift with the cash that should be in the drawer, its
/// pay-in/out, close, and the history. Hidden entirely when the owner turned
/// shifts off in the dashboard.
class ShiftsScreen extends StatefulWidget {
  const ShiftsScreen({super.key});

  @override
  State<ShiftsScreen> createState() => _ShiftsScreenState();
}

class _ShiftsScreenState extends State<ShiftsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ShiftsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final perms = context.select<AuthBloc, bool>(
      (b) => b.state.permissions.isOwner || b.state.permissions.isManager,
    );

    return DsPage.pushed(
      title: tr.sfTitle,
      child: BlocBuilder<ShiftsCubit, ShiftsState>(
        builder: (context, s) {
          final canOperate = perms || s.features.cashiersMayOperateShifts;
          return ListView(
            padding: EdgeInsetsDirectional.fromSTEB(
              ds.space.md,
              DsPage.contentTop(context) + ds.space.md,
              ds.space.md,
              ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: _body(context, s, canOperate),
          );
        },
      ),
    );
  }

  List<Widget> _body(BuildContext context, ShiftsState s, bool canOperate) {
    final tr = context.tr;
    final ds = context.ds;
    final cubit = context.read<ShiftsCubit>();
    if (s.loading) {
      return [
        Padding(
          padding: EdgeInsets.all(ds.space.xl3),
          child: Center(
            child: SizedBox(
              width: ds.space(24),
              height: ds.space(24),
              child: const DsSpinner(),
            ),
          ),
        ),
      ];
    }
    if (s.failed) {
      return [
        DsErrorView(
          title: tr.sfLoadFailed,
          retryLabel: tr.sfTryAgain,
          onRetry: cubit.load,
        ),
      ];
    }
    if (!s.features.shiftsEnabled) {
      return [
        DsEmptyView(
          icon: PhosphorIconsRegular.clock,
          title: tr.sfOffTitle,
          message: tr.sfOffHelp,
        ),
      ];
    }
    return [
      if (s.needsCount > 0 && s.features.cashDrawer) ...[
        DsInlineAlert.warning(message: tr.sfNeedsCountBanner(s.needsCount)),
        DsGap.v(ds.space.sm),
      ],
      if (s.open == null)
        DsEmptyView(
          icon: PhosphorIconsRegular.clock,
          title: tr.sfNoShiftTitle,
          message: tr.sfNoShiftHelp,
          actionLabel: canOperate ? tr.sfActOpen : null,
          onAction: canOperate
              ? () => showShiftActionSheet(
                  context,
                  cubit: cubit,
                  mode: ShiftSheetMode.open,
                )
              : null,
        )
      else
        ..._openShift(context, s, canOperate),
      DsGap.v(ds.space.lg),
      ..._history(context, s),
    ];
  }

  List<Widget> _openShift(
    BuildContext context,
    ShiftsState s,
    bool canOperate,
  ) {
    final tr = context.tr;
    final ds = context.ds;
    final cubit = context.read<ShiftsCubit>();
    final open = s.open!;
    final f = s.figures!;
    final off = s.offset;
    final since = shiftClock(open.openedAt, off);
    final who = open.origin == ShiftOrigin.auto
        ? tr.sfOpenedAuto(since)
        : tr.sfOpenedBy(since, open.openedByName ?? '—');
    final drawer = s.features.cashDrawer;

    DsListItem row(String title, BigInt v, {bool minus = false}) => DsListItem(
      child: DsListText.oneLine(title),
      trailing: DsListTrailing(
        variant: DsListTrailingVariant.text1Line,
        text: '${minus && v > BigInt.zero ? '−' : ''}${shiftMoney(v)}',
      ),
    );

    return [
      DecoratedBox(
        decoration: ShapeDecoration(
          color: ds.brand.brandBackgroundSecondary,
          shape: DsShape.adaptive(
            borderRadius: BorderRadius.circular(ds.radius.xl),
          ),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.all(ds.space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ds.space.xs2,
            children: [
              DsText.footnote(
                drawer ? tr.sfExpected : tr.sfCurrent,
                color: ds.color.globalForegroundSecondary,
              ),
              if (drawer)
                DsAmount(
                  value: shiftMoney(f.expected),
                  size: DsAmountSize.title2,
                  align: DsAmountAlign.start,
                )
              else
                Row(
                  spacing: ds.space.xl,
                  children: [
                    _Stat(label: tr.sfSales, value: '${f.salesCount}'),
                    _Stat(
                      label: tr.sfTotal,
                      value: shiftMoney(f.salesTotal ?? BigInt.zero),
                    ),
                  ],
                ),
              DsText.footnote(who, color: ds.color.globalForegroundSecondary),
            ],
          ),
        ),
      ),
      DsGap.v(ds.space.sm),
      if (drawer)
        DsList(
          hasBackground: true,
          hasDivider: true,
          children: [
            row(tr.sfOpening, f.parts.opening),
            row(tr.sfCashSales, f.parts.cashSales),
            row(tr.sfDebtPayments, f.parts.debtPayments),
            row(tr.sfPayIns, f.parts.payIns),
            row(tr.sfRefunds, f.parts.refunds + f.parts.cancels, minus: true),
            row(tr.sfPayOuts, f.parts.payOuts, minus: true),
          ],
        )
      else ...[
        DsList(
          hasBackground: true,
          hasDivider: true,
          children: [
            row('${tr.sfActOpen} · ${tr.sfCashSales}', f.parts.cashSales),
            for (final o in f.other) row(o.method, o.amount),
          ],
        ),
        DsGap.v(ds.space.xs),
        DsText.footnote(
          tr.sfDrawerOff,
          color: ds.color.globalForegroundSecondary,
        ),
      ],
      if (drawer && f.other.isNotEmpty) ...[
        DsGap.v(ds.space.xs),
        DsText.footnote(
          tr.sfOther(
            f.other
                .map((o) => '${o.method} ${shiftMoney(o.amount)}')
                .join(', '),
          ),
          color: ds.color.globalForegroundSecondary,
        ),
      ],
      DsGap.v(ds.space.md),
      if (drawer)
        Row(
          spacing: ds.space.xs,
          children: [
            Expanded(
              child: DsButton.secondary(
                label: tr.sfActPayIn,
                onPressed: () => showShiftActionSheet(
                  context,
                  cubit: cubit,
                  mode: ShiftSheetMode.payIn,
                  expected: f.expected,
                ),
              ),
            ),
            Expanded(
              child: DsButton.secondary(
                label: tr.sfActPayOut,
                onPressed: () => showShiftActionSheet(
                  context,
                  cubit: cubit,
                  mode: ShiftSheetMode.payOut,
                  expected: f.expected,
                ),
              ),
            ),
          ],
        ),
      if (canOperate) ...[
        DsGap.v(ds.space.xs),
        DsButton.primary(
          label: tr.sfActClose,
          onPressed: () => drawer
              ? showShiftActionSheet(
                  context,
                  cubit: cubit,
                  mode: ShiftSheetMode.close,
                  expected: f.expected,
                )
              : _closeWithoutCount(context),
        ),
      ],
    ];
  }

  Future<void> _closeWithoutCount(BuildContext context) async {
    final tr = context.tr;
    final cubit = context.read<ShiftsCubit>();
    final ok = await showDsConfirmSheet(
      context,
      title: tr.sfWClose,
      confirmLabel: tr.sfActClose,
      cancelLabel: tr.cancel,
    );
    if (!ok || !context.mounted) return;
    final r = await cubit.closeShift();
    if (!context.mounted) return;
    shiftToast(context, r, tr.sfDoneClose);
  }

  List<Widget> _history(BuildContext context, ShiftsState s) {
    final tr = context.tr;
    final ds = context.ds;
    final cubit = context.read<ShiftsCubit>();
    if (s.history.isEmpty) {
      return [
        DsListHeader(title: tr.sfHistory),
        DsGap.v(ds.space.xs),
        DsText.subheadline(
          tr.sfHistoryEmpty,
          color: ds.color.globalForegroundSecondary,
        ),
      ];
    }
    return [
      DsList(
        header: DsListHeader(title: tr.sfHistory),
        hasBackground: true,
        hasDivider: true,
        children: [
          for (final h in s.history)
            DsListItem(
              onTap: () => _detail(context, h),
              trailing: s.features.cashDrawer ? _StatePill(shift: h) : null,
              child: DsListText.twoLine(
                shiftSpan(h.openedAt, h.closedAt, s.offset),
                twoLineType: DsListTextTwoLineType.labelText,
                subtitle: h.origin == ShiftOrigin.auto
                    ? tr.sfOriginAuto
                    : tr.sfOriginManual,
              ),
            ),
        ],
      ),
      if (s.hasMore) ...[
        DsGap.v(ds.space.sm),
        DsButton.secondary(label: tr.sfShowMore, onPressed: cubit.loadMore),
      ],
    ];
  }

  Future<void> _detail(BuildContext context, ShiftInfo shift) {
    final cubit = context.read<ShiftsCubit>();
    return showDsSheet<void>(
      context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: _ShiftDetailSheet(shift: shift),
      ),
    );
  }
}

class _ShiftDetailSheet extends StatelessWidget {
  const _ShiftDetailSheet({required this.shift});

  final ShiftInfo shift;

  /// Shares this shift's summary (the same rows as the sheet).
  Future<void> _share(BuildContext context, ShiftFigures f, bool drawer) async {
    final tr = context.tr;
    final cubit = context.read<ShiftsCubit>();
    final offset = cubit.state.offset;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final locale = Localizations.localeOf(context).toLanguageTag();
    await shareReport(
      context,
      (name) => buildShiftShareDoc(
        tr: tr,
        locale: locale,
        isRtl: rtl,
        businessName: name,
        shift: shift,
        figures: f,
        drawer: drawer,
        offset: offset,
        now: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final cubit = context.read<ShiftsCubit>();
    final s = cubit.state;
    return DsOverlay(
      title: shiftSpan(shift.openedAt, shift.closedAt, s.offset),
      child: FutureBuilder(
        future: cubit.detail(shift),
        builder: (context, snap) {
          if (!snap.hasData) {
            return Padding(
              padding: EdgeInsets.all(ds.space.xl3),
              // heightFactor: 1 so the loading state shrinks to the spinner
              // instead of growing the sheet to its full available height.
              child: Center(
                heightFactor: 1,
                child: SizedBox(
                  width: ds.space(24),
                  height: ds.space(24),
                  child: const DsSpinner(),
                ),
              ),
            );
          }
          final f = snap.data!.$1;
          final drawer = s.features.cashDrawer;
          DsListItem row(String t, BigInt v) => DsListItem(
            child: DsListText.oneLine(t),
            trailing: DsListTrailing(
              variant: DsListTrailingVariant.text1Line,
              text: shiftMoney(v),
            ),
          );
          return SingleChildScrollView(
            padding: EdgeInsetsDirectional.symmetric(horizontal: ds.space.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.sm,
              children: [
                DsList(
                  hasBackground: true,
                  children: [
                    DsListItem(
                      leading: DsListLeading.glyph(PhosphorIconsRegular.export),
                      onTap: () => _share(context, f, drawer),
                      child: DsListText.oneLine(tr.sfShareSummary),
                    ),
                  ],
                ),
                DsList(
                  hasBackground: true,
                  hasDivider: true,
                  children: [
                    if (drawer) ...[
                      row(tr.sfOpening, f.parts.opening),
                      row(tr.sfCashSales, f.parts.cashSales),
                      row(tr.sfPayIns, f.parts.payIns),
                      row(tr.sfRefunds, f.parts.refunds),
                      row(tr.sfPayOuts, f.parts.payOuts),
                      row(tr.sfLExpected, shift.expected ?? f.expected),
                      if (shift.counted != null)
                        row(tr.sfLCounted, shift.counted!),
                    ] else ...[
                      row(tr.sfCashSales, f.parts.cashSales),
                      for (final o in f.other) row(o.method, o.amount),
                      row(tr.sfTotal, f.salesTotal ?? BigInt.zero),
                    ],
                  ],
                ),
                if (drawer && shift.state == ShiftState.needsCount)
                  DsButton.primary(
                    label: tr.sfActCount,
                    onPressed: () {
                      Navigator.of(context).pop();
                      showShiftActionSheet(
                        context,
                        cubit: cubit,
                        mode: ShiftSheetMode.count,
                        shift: shift,
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill({required this.shift});

  final ShiftInfo shift;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final (String label, DsBadgeType type) = switch (shift.state) {
      ShiftState.needsCount => (tr.sfChipNeedsCount, DsBadgeType.warning),
      ShiftState.counted => _diff(tr),
      ShiftState.open => (tr.sfChipOpen(''), DsBadgeType.positive),
    };
    return DsBadge.text(label, type: type, state: DsBadgeState.secondary);
  }

  (String, DsBadgeType) _diff(AppLocalizations tr) {
    final d = shift.difference ?? BigInt.zero;
    if (d == BigInt.zero) return (tr.sfDiffEven, DsBadgeType.positive);
    return d.isNegative
        ? (tr.sfDiffShort(shiftMoney(-d)), DsBadgeType.negative)
        : (tr.sfDiffOver(shiftMoney(d)), DsBadgeType.info);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DsText.footnote(label, color: ds.color.globalForegroundSecondary),
        DsAmount(
          value: value,
          size: DsAmountSize.title3,
          align: DsAmountAlign.start,
        ),
      ],
    );
  }
}
