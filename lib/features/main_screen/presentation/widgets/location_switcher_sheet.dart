import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/business/data/models/responses/business_response_dto.dart';
import 'package:amana_pos/features/pos/presentation/bloc/pos_bloc.dart';
import 'package:amana_pos/theme/phosphor_icons.dart';
import 'package:amana_pos/widgets/app_sheet.dart';
import 'package:amana_pos/widgets/app_sheet_list.dart';
import 'package:flutter/material.dart';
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
    final shops =
        business.shops
            ?.where((shop) => shop.id != null && (shop.isActive ?? true))
            .toList() ??
        [];

    return AppSheet(
      title: context.tr.lsSwitchLocation,
      subtitle: business.name ?? 'Workspace',
      trailingAction: AppSheetAction(
        label: context.tr.done,
        emphasized: true,
        onTap: () => Navigator.of(context).pop(),
      ),
      keyboardSafe: false,
      child: AppSheetList(
        dividerIndent: AppSheetList.iconIndent,
        children: [
          for (final shop in shops)
            AppSheetRow(
              icon: PhosphorIconsRegular.storefront,
              title: shop.name ?? 'Shop',
              selected: shop.id == selectedShopId,
              onTap: shop.id == selectedShopId
                  ? null
                  : () {
                      final shopId = shop.id;
                      if (shopId == null || shopId.isEmpty) return;

                      context.read<PosBloc>().add(
                        PosShopSelected(
                          shopId: shopId,
                          shopName: shop.name ?? 'Shop',
                        ),
                      );

                      Navigator.of(context).pop();
                    },
            ),
        ],
      ),
    );
  }
}
