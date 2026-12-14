import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/auth_bloc/auth_bloc.dart' hide BusinessStatus;
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/bloc/business_bloc.dart';
import 'package:amana_pos/features/business/presentation/widgets/settings/business_form_parts.dart';
import 'package:amana_pos/features/business/presentation/widgets/settings/business_helpers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Shops of the business: list with swipe deactivate / reactivate.
class ShopsScreen extends StatelessWidget {
  const ShopsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final fallback = context.select<AuthBloc, BusinessData?>(
      (b) => b.state.defaultBusiness,
    );

    return BlocBuilder<BusinessBloc, BusinessState>(
      builder: (context, state) {
        final business = currentBusiness(state, fallback);
        final shops = business?.shops ?? const <ShopData>[];
        final loading =
            business == null &&
            (state.businessStatus == BusinessStatus.initial ||
                state.businessStatus == BusinessStatus.loading);

        return DsPage.pushed(
          title: tr.shpTitle,
          trailing: business?.id == null
              ? null
              : DsButton.neutral(
                  icon: PhosphorIconsRegular.plus,
                  semanticLabel: tr.shAdd,
                  size: DsButtonSize.md,
                  isElevated: true,
                  onPressed: () =>
                      openShopForm(context, businessId: business!.id!),
                ),
          child: ListView(
            clipBehavior: Clip.none,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              DsPage.contentTop(context),
              ds.space.md,
              ds.space.xl3 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              if (loading)
                const ShopsSkeleton()
              else if (shops.isEmpty)
                DsEmptyView(
                  icon: PhosphorIconsRegular.storefront,
                  title: tr.shpEmptyTitle,
                  message: tr.shpEmptyBody,
                  actionLabel: tr.shAdd,
                  onAction: () {
                    final id = business?.id;
                    if (id == null) return;
                    openShopForm(context, businessId: id);
                  },
                )
              else ...[
                _ShopList(businessId: business!.id!, shops: shops),
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: ds.space.md,
                    end: ds.space.md,
                    top: ds.space.xs,
                  ),
                  child: DsText.footnote(
                    tr.shSwipeHint,
                    color: ds.color.globalForegroundTertiary,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ShopList extends StatelessWidget {
  final String businessId;
  final List<ShopData> shops;

  const _ShopList({required this.businessId, required this.shops});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return DsList(
      hasBackground: true,
      hasDivider: true,
      children: [
        for (var i = 0; i < shops.length; i++)
          DsSwipeActions(
            actions: [
              shops[i].isActive == false
                  ? DsSwipeAction(
                      label: tr.shSwipeReactivate,
                      icon: PhosphorIconsRegular.arrowUUpLeft,
                      mirrorInRtl: true,
                      tone: DsSwipeTone.brand,
                      onPressed: () => setShopActive(
                        context,
                        businessId: businessId,
                        shop: shops[i],
                        active: true,
                      ),
                    )
                  : DsSwipeAction(
                      label: tr.shSwipeDeactivate,
                      icon: PhosphorIconsRegular.prohibit,
                      tone: DsSwipeTone.negative,
                      onPressed: () => setShopActive(
                        context,
                        businessId: businessId,
                        shop: shops[i],
                        active: false,
                      ),
                    ),
            ],
            child: _ShopRow(
              key: ValueKey(shops[i].id ?? i),
              shop: shops[i],
              onTap: () =>
                  openShopForm(context, businessId: businessId, shop: shops[i]),
            ),
          ),
      ],
    );
  }
}

class _ShopRow extends StatelessWidget {
  final ShopData shop;
  final VoidCallback onTap;

  const _ShopRow({super.key, required this.shop, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final isActive = shop.isActive != false;
    final name = shop.name?.trim();
    final address = shop.address?.trim();
    final title = name?.isNotEmpty == true ? name! : tr.shop;

    return DsListItem(
      onTap: onTap,
      state: isActive ? DsListItemState.normal : DsListItemState.disabled,
      leading: DsListLeading.glyph(PhosphorIconsRegular.storefront),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: context.ds.space.xs,
        children: [
          if (!isActive) DsBadge.textBasic(tr.shInactive),
          const DsListTrailing(variant: DsListTrailingVariant.chevron),
        ],
      ),
      child: address?.isNotEmpty == true
          ? DsListText.twoLine(
              title,
              twoLineType: DsListTextTwoLineType.labelText,
              subtitle: address,
            )
          : DsListText.oneLine(title),
    );
  }
}
