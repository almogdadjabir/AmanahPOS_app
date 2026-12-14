import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LocationSwitcherSheet extends StatelessWidget {
  const LocationSwitcherSheet({
    super.key,
    required this.business,
    required this.selectedShopId,
  });

  final BusinessData business;
  final String? selectedShopId;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final shops =
        business.shops
            ?.where((shop) => shop.id != null && (shop.isActive ?? true))
            .toList() ??
        [];

    return Align(
      alignment: Alignment.bottomCenter,
      // Shrink to the card: a full-height root swallows taps above it.
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.all(ds.space.md),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: DsShape.adaptive(
              borderRadius: BorderRadius.circular(ds.radius.xl3),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(ds.space.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: ds.space.sm,
              children: [
                DsListHeader(
                  title: context.tr.lsSwitchLocation,
                  size: DsListHeaderSize.big,
                  bigType: DsListHeaderBigType.titleWithSubtitleAndLabel,
                  subtitle: business.name ?? context.tr.selectBranch,
                ),
                DsList(
                  hasDivider: true,
                  children: [
                    for (final shop in shops)
                      DsListItem(
                        leading: DsListLeading.glyph(
                          PhosphorIconsRegular.storefront,
                        ),
                        state: shop.id == selectedShopId
                            ? DsListItemState.selected
                            : DsListItemState.normal,
                        onTap: shop.id == selectedShopId
                            ? null
                            : () {
                                final shopId = shop.id;
                                if (shopId == null || shopId.isEmpty) return;

                                context.read<PosBloc>().add(
                                  PosShopSelected(
                                    shopId: shopId,
                                    shopName: shop.name ?? '',
                                  ),
                                );

                                Navigator.of(context).pop();
                              },
                        child: DsListText.oneLine(shop.name ?? context.tr.shop),
                      ),
                  ],
                ),
                DsButton.neutral(
                  label: context.tr.done,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
