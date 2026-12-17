import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/offline/presentation/widgets/offline_cached_image.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_card.dart';
import 'package:amana_pos/features/business/presentation/widgets/home/home_format.dart';
import 'package:amana_pos/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter/widgets.dart';

/// Best products of the day: initial tile, name, quantity, amount.
class HomeTopSellers extends StatelessWidget {
  final List<TopSeller> sellers;

  const HomeTopSellers({super.key, required this.sellers});

  @override
  Widget build(BuildContext context) {
    if (sellers.isEmpty) return const SizedBox.shrink();
    final tr = context.tr;
    final shown = sellers.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionLabel(tr.homeTopSellers),
        DsList(
          hasBackground: true,
          hasDivider: true,
          children: [for (final seller in shown) _SellerRow(seller: seller)],
        ),
      ],
    );
  }
}

class _SellerRow extends StatelessWidget {
  final TopSeller seller;

  const _SellerRow({required this.seller});

  @override
  Widget build(BuildContext context) {
    final name = seller.name.trim();
    final initial = name.isEmpty ? '' : String.fromCharCode(name.runes.first);

    return DsListItem(
      leading: DsListLeading.glyphChild(
        _Thumb(seller: seller, initial: initial),
      ),
      // Capped and scaled: a big amount at a large text size would otherwise
      // be wider than the row can give it.
      trailing: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.4,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerEnd,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: DsListTrailing(
              variant: DsListTrailingVariant.text1Line,
              text: homeMoney(seller.grossAmount),
              isBold: true,
            ),
          ),
        ),
      ),
      child: DsListText.twoLine(
        name,
        twoLineType: DsListTextTwoLineType.labelText,
        subtitle: context.tr.homeSoldQty(homeQty(seller.quantitySold)),
      ),
    );
  }
}

/// Product photo when there is one, else the initial.
class _Thumb extends StatelessWidget {
  final TopSeller seller;
  final String initial;

  const _Thumb({required this.seller, required this.initial});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final fallback = Center(
      child: DsText.headline(
        initial,
        color: ds.color.globalForegroundSecondary,
      ),
    );
    final url = seller.thumbnailUrl;

    return Container(
      width: ds.space(40),
      height: ds.space(40),
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        color: ds.color.globalBackgroundMuted,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(ds.radius.md),
        ),
      ),
      child: url == null || url.trim().isEmpty
          ? fallback
          : OfflineCachedImage(
              imageUrl: url,
              placeholder: fallback,
              errorWidget: fallback,
            ),
    );
  }
}
