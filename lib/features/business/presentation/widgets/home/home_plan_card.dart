import 'package:amana_pos/utilities/currency_label.dart';
import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_card.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_format.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/business/domain/subscription_days.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

/// Slim subscription row: plan name, price, time-left bar and badge.
class HomePlanCard extends StatelessWidget {
  final BusinessData data;

  const HomePlanCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final sub = data.activeSubscription;

    final hasSub = sub != null;
    final isFree = sub?.isFree ?? true;
    final clock = getIt<BusinessClock>();
    final daysLeft = sub == null
        ? 0
        : subscriptionDaysLeft(
            endDate: sub.endDate,
            serverDaysRemaining: sub.daysRemaining,
            today: clock.today(),
            zone: clock.zone,
          );
    final isExpired = hasSub && !isFree && daysLeft <= 0;
    final soon = hasSub && !isFree && daysLeft > 0 && daysLeft <= 7;

    final badgeType = !hasSub || soon
        ? DsBadgeType.warning
        : isExpired
        ? DsBadgeType.negative
        : DsBadgeType.brand;
    final accent = badgeType == DsBadgeType.warning
        ? ds.color.systemWarningForegroundPrimary
        : badgeType == DsBadgeType.negative
        ? ds.color.systemNegativeForegroundPrimary
        : ds.brand.brandBackgroundPrimary;
    final tint = badgeType == DsBadgeType.warning
        ? ds.color.systemWarningBackgroundSecondary
        : badgeType == DsBadgeType.negative
        ? ds.color.systemNegativeBackgroundSecondary
        : ds.brand.brandBackgroundSecondary;

    final title = sub?.name ?? tr.homePlanNone;
    final subtitle = !hasSub
        ? tr.homePlanContact
        : isFree
        ? tr.homePlanFree
        : _price(tr, sub.price, sub.currency, sub.billingPeriod) ??
              tr.homePlanPaid;
    final badge = !hasSub
        ? tr.homePlanInactive
        : isFree
        ? tr.homePlanNoExpiry
        : isExpired
        ? tr.homePlanExpired
        : tr.homePlanDaysLeft(daysLeft);
    final endDay = isFree ? null : subscriptionEndDay(sub?.endDate, clock.zone);
    final endsOn = endDay == null
        ? null
        : tr.homePlanEndsOn(
            homeDate(
              '${endDay.year.toString().padLeft(4, '0')}-'
              '${endDay.month.toString().padLeft(2, '0')}-'
              '${endDay.day.toString().padLeft(2, '0')}',
              Localizations.localeOf(context).toLanguageTag(),
            ),
          );

    final progress = !hasSub
        ? 0.0
        : isFree
        ? 1.0
        : isExpired
        ? 0.0
        : (daysLeft / _cycleDays(sub)).clamp(0.0, 1.0);

    return Padding(
      padding: EdgeInsets.only(top: ds.space.lg),
      child: HomeCard(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: ds.space.md,
                vertical: ds.space.sm,
              ),
              child: Row(
                spacing: ds.space.sm,
                children: [
                  Container(
                    width: ds.space(40),
                    height: ds.space(40),
                    decoration: ShapeDecoration(
                      color: tint,
                      shape: DsShape.adaptive(
                        borderRadius: BorderRadius.circular(ds.radius.md),
                      ),
                    ),
                    child: Center(
                      child: DsIcon(
                        isFree && hasSub
                            ? PhosphorIconsRegular.gift
                            : PhosphorIconsRegular.medal,
                        size: ds.space(20),
                        color: accent,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DsText.headline(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        DsText.footnote(
                          endsOn == null ? subtitle : '$subtitle · $endsOn',
                          color: ds.color.globalForegroundTertiary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        DsGap.v(ds.space.xs),
                        // In the column, not beside it: a long badge at large text
                        // sizes has no room in the row.
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: DsBadge.text(badge, type: badgeType),
                        ),
                        DsGap.v(ds.space.xs),
                        DsClip(
                          borderRadius: BorderRadius.circular(ds.radius.full),
                          child: SizedBox(
                            height: ds.space.xs2,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: ColoredBox(
                                    color: ds.color.globalBackgroundMuted,
                                  ),
                                ),
                                FractionallySizedBox(
                                  alignment: AlignmentDirectional.centerStart,
                                  widthFactor: progress,
                                  child: ColoredBox(color: accent),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (hasSub) ...[
              const DsDivider(),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: ds.space.md,
                  vertical: ds.space.sm,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: DsText.footnote(
                    // A plan capped at one branch never mentions branches.
                    sub.maxShops == 1
                        ? tr.homePlanLimitsSingle(
                            _limit(sub.maxProducts, tr.homePlanUnlimited),
                            _limit(sub.maxUsers, tr.homePlanUnlimited),
                          )
                        : tr.homePlanLimits(
                            _limit(sub.maxShops, tr.homePlanUnlimited),
                            _limit(sub.maxProducts, tr.homePlanUnlimited),
                            _limit(sub.maxUsers, tr.homePlanUnlimited),
                          ),
                    color: ds.color.globalForegroundTertiary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _limit(int? value, String unlimited) =>
      value == null || value <= 0 ? unlimited : '$value';

  /// Cycle length: the plan's own, else start to end date, else 30.
  int _cycleDays(ActiveSubscription sub) {
    final cycle = sub.billingCycleDays;
    if (cycle != null && cycle > 0) return cycle;

    final start = DateTime.tryParse(sub.startDate ?? '');
    final end = DateTime.tryParse(sub.endDate ?? '');
    if (start != null && end != null) {
      final days = end.difference(start).inDays;
      if (days > 0) return days;
    }
    return 30;
  }

  String? _price(
    AppLocalizations tr,
    String? price,
    String? currency,
    String? period,
  ) {
    final p = price?.trim() ?? '';
    if (p.isEmpty) return null;
    final value = double.tryParse(p);
    final shown = value == null ? p : homeMoney(value);
    final code = currency?.trim() ?? '';
    final text = code.isEmpty ? shown : '$shown ${currencyLabel(tr, code)}';
    return switch (period) {
      'monthly' => tr.homePlanPriceMonthly(text),
      'yearly' => tr.homePlanPriceYearly(text),
      _ => text,
    };
  }
}
