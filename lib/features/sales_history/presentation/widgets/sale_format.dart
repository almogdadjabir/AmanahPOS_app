import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/sales_history/data/models/sale_history_item.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Shared by the sales list, sale detail, return and reports screens.

/// "26,400" (no unit). Fractions only when there is one.
String saleNumber(num value) {
  final f = value % 1 == 0
      ? NumberFormat.decimalPattern('en_US')
      : (NumberFormat.decimalPattern('en_US')..maximumFractionDigits = 2);
  return f.format(value);
}

/// "26,400 SDG" / "26,400 ج.س". [sign] goes in front of the digits.
String saleMoney(BuildContext context, num value, {String sign = ''}) =>
    '${dsFigure(context, '$sign${saleNumber(value)}')} ${context.tr.shUnit}';

/// Quantity text: 3, 2.5, 0.125.
String saleQty(num value) {
  if (value % 1 == 0) return value.toInt().toString();
  var s = value.toStringAsFixed(3);
  s = s.replaceFirst(RegExp(r'0+$'), '');
  return s.endsWith('.') ? s.substring(0, s.length - 1) : s;
}

/// HH:mm on the business clock (never the device's own zone).
String saleTime(DateTime date) => saleTimeAt(getIt<BusinessClock>(), date);

/// [saleTime] against an explicit [clock].
String saleTimeAt(BusinessClock clock, DateTime date) =>
    DateFormat('HH:mm', 'en_US').format(clock.toBusinessWallTime(date));

/// Today / Yesterday / weekday (within a week) / d MMM yyyy, counted in
/// business days, so it always agrees with Home and the reports.
String saleDayLabel(BuildContext context, DateTime date) => saleDayLabelAt(
  context.tr,
  Localizations.localeOf(context).toLanguageTag(),
  getIt<BusinessClock>(),
  date,
);

/// [saleDayLabel] against an explicit [clock] and [locale].
String saleDayLabelAt(
  AppLocalizations tr,
  String locale,
  BusinessClock clock,
  DateTime date,
) {
  final diff = clock.daysAgo(date);
  if (diff == 0) return tr.shDateToday;
  if (diff == 1) return tr.shDateYesterday;
  final wall = clock.toBusinessWallTime(date);
  if (diff > 1 && diff < 7) return DateFormat.EEEE(locale).format(wall);
  return DateFormat.yMMMd(locale).format(wall);
}

/// "Today · 09:41".
String saleWhen(BuildContext context, DateTime date) =>
    context.tr.shWhen(saleDayLabel(context, date), saleTime(date));

String salePaymentName(BuildContext context, String method) =>
    salePaymentLabel(context.tr, method);

/// Same as [salePaymentName] without a BuildContext (the shared pages).
String salePaymentLabel(AppLocalizations tr, String method) {
  return switch (method) {
    'cash' => tr.shPayCash,
    'bankak' => tr.shPayBankak,
    'card' => tr.shPayCard,
    'bank_transfer' => tr.bankTransfer,
    'mobile_wallet' => tr.wallet,
    'split' => tr.spOption,
    'credit' => tr.dtOnAccount,
    '' || 'unknown' => tr.rpPayNotRecorded,
    _ => method,
  };
}

/// Rows and the detail hero: cash orange, Bankak violet, everything else muted.
class SalePaymentTile extends StatelessWidget {
  final String method;
  final double size;
  final bool dimmed;

  const SalePaymentTile({
    super.key,
    required this.method,
    this.size = 44,
    this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    final (bg, fg, icon) = switch (method) {
      'cash' => (
        c.accentOrangeBackgroundSecondary,
        c.accentOrangeForegroundSecondary,
        PhosphorIconsRegular.money,
      ),
      'bankak' => (
        c.accentVioletBackgroundSecondary,
        c.accentVioletForegroundSecondary,
        PhosphorIconsRegular.deviceMobile,
      ),
      _ => (
        c.globalBackgroundMuted,
        c.globalForegroundSecondary,
        PhosphorIconsRegular.creditCard,
      ),
    };
    final isHero = size >= 56;
    final tile = Container(
      width: ds.space(size),
      height: ds.space(size),
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: bg,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(
            isHero ? ds.radius.lg : ds.radius.md,
          ),
        ),
      ),
      child: DsIcon(icon, size: isHero ? 26 : 22, color: fg),
    );
    return dimmed
        ? Opacity(opacity: DsOpacity.o50 + DsOpacity.o5, child: tile)
        : tile;
  }
}

enum SalePillKind { neutral, bad, ok }

/// Small status pill. [SaleStatusPill.forSale] returns null for a normal
/// completed sale (rows stay quiet; the detail hero uses [completed]).
class SaleStatusPill extends StatelessWidget {
  final String label;
  final SalePillKind kind;
  final IconData? icon;

  const SaleStatusPill({
    super.key,
    required this.label,
    this.kind = SalePillKind.neutral,
    this.icon,
  });

  static Widget? forSale(BuildContext context, SaleHistoryItem sale) {
    final tr = context.tr;
    if (sale.isOfflinePending) {
      if (sale.status == SaleHistoryStatus.failed) {
        return SaleStatusPill(
          label: tr.shPillSyncFailed,
          kind: SalePillKind.bad,
          icon: PhosphorIconsRegular.warning,
        );
      }
      return SaleStatusPill(
        label: tr.shPillNotSynced,
        icon: PhosphorIconsRegular.clock,
      );
    }
    return switch (sale.status) {
      SaleHistoryStatus.failed => SaleStatusPill(
        label: tr.shPillSyncFailed,
        kind: SalePillKind.bad,
        icon: PhosphorIconsRegular.warning,
      ),
      SaleHistoryStatus.pending => SaleStatusPill(
        label: tr.shPillNotSynced,
        icon: PhosphorIconsRegular.clock,
      ),
      SaleHistoryStatus.refunded => SaleStatusPill(
        label: tr.shPillReturned,
        kind: SalePillKind.bad,
      ),
      SaleHistoryStatus.partialRefund => SaleStatusPill(
        label: tr.shPillPartial,
        kind: SalePillKind.bad,
      ),
      _ => null,
    };
  }

  factory SaleStatusPill.completed(BuildContext context) => SaleStatusPill(
    label: context.tr.shStatusCompleted,
    kind: SalePillKind.ok,
  );

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.color;
    final (bg, fg) = switch (kind) {
      SalePillKind.neutral => (
        c.globalBackgroundMuted,
        c.globalForegroundSecondary,
      ),
      SalePillKind.bad => (
        c.systemNegativeBackgroundSecondary,
        c.systemNegativeForegroundPrimary,
      ),
      SalePillKind.ok => (
        c.systemPositiveBackgroundSecondary,
        c.systemPositiveForegroundPrimary,
      ),
    };
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: ds.space.xs,
        vertical: ds.space.xs2 / 2,
      ),
      decoration: ShapeDecoration(color: bg, shape: StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: ds.space.xs2,
        children: [
          if (icon != null) DsIcon(icon!, size: 12, color: fg),
          Flexible(child: DsText.caption1(label, maxLines: 1, color: fg)),
        ],
      ),
    );
  }
}
