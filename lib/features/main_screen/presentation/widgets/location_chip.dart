import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/shop_scope.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/business/presentation/widgets/business_avatar.dart';
import 'package:amana_pos/features/main_screen/presentation/widgets/location_switcher_sheet.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LocationChip extends StatelessWidget {
  const LocationChip({
    super.key,
    required this.business,
    required this.selectedShopId,
  });

  final BusinessData? business;
  final String? selectedShopId;

  ShopData? _selectedShop() {
    final shops = business?.shops ?? const <ShopData>[];
    if (selectedShopId != null && selectedShopId!.isNotEmpty) {
      for (final shop in shops) {
        if (shop.id == selectedShopId) return shop;
      }
    }
    final active = shops.where((s) => s.id != null && (s.isActive ?? true));
    return active.isEmpty ? null : active.first;
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final hasMultiple = businessHasMultipleShops(business);

    // One branch: the business name ("Main Branch" says nothing). Several:
    // only the branch you are working in, the business name is not repeated.
    final shop = _selectedShop();
    final businessName = business?.name?.trim() ?? '';
    final shopName = shop?.name?.trim() ?? '';
    final branchName = !hasMultiple && businessName.isNotEmpty
        ? businessName
        : shopName.isNotEmpty
        ? shopName
        : businessName.isNotEmpty
        ? businessName
        : context.tr.selectBranch;

    return DsTouchTarget(
      child: DsPressable(
        onPressed: hasMultiple
            ? () => showDsSheet<void>(
                context,
                builder: (_) => BlocProvider.value(
                  value: context.read<PosBloc>(),
                  child: LocationSwitcherSheet(
                    business: business!,
                    selectedShopId: selectedShopId,
                  ),
                ),
              )
            : null,
        child: Container(
          constraints: BoxConstraints(
            minHeight: ds.space(40),
            maxWidth: ds.space(190),
          ),
          padding: EdgeInsetsDirectional.only(
            start: ds.space.xs2,
            end: ds.space.sm,
          ),
          decoration: ShapeDecoration(
            color: ds.color.globalBackgroundElevated,
            shape: StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ds.space.xs,
            children: [
              // The business's own mark, as a small circle at the chip's start.
              BusinessAvatar(
                name: businessName,
                logoUrl: business?.logo,
                size: DsAvatarSize.s,
              ),
              Flexible(
                child: DsText.footnote(
                  branchName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (hasMultiple)
                DsIcon(
                  PhosphorIconsRegular.caretDown,
                  size: ds.space(12),
                  color: ds.color.globalForegroundTertiary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
