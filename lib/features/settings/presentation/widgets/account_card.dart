import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/features/business/presentation/widgets/business_avatar.dart';
import 'package:flutter/widgets.dart';

/// The top of More, like the account card of iOS Settings: who is signed in,
/// then which business they work for and as what.
class AccountCard extends StatelessWidget {
  final String name;
  final String phone;
  final String role;
  final String? businessName;
  final String? logoUrl;
  final VoidCallback onProfileTap;

  /// Null when this user may not open the business.
  final VoidCallback? onBusinessTap;

  const AccountCard({
    super.key,
    required this.name,
    required this.phone,
    required this.role,
    required this.onProfileTap,
    this.businessName,
    this.logoUrl,
    this.onBusinessTap,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final business = businessName?.trim() ?? '';
    // Both pictures share a column, so both rows' text starts on one line.
    final pictureWidth = ds.space(54);

    Widget caret() => DsIcon(
      PhosphorIconsRegular.caretRight,
      size: 16,
      mirrorInRtl: true,
      color: ds.color.globalForegroundDisabled,
    );

    return DsList(
      hasBackground: true,
      hasDivider: true,
      spacing: DsSpace.zero,
      children: [
        DsListItem(
          onTap: onProfileTap,
          minRowHeight: 84,
          leading: DsAvatar(name.isEmpty ? '?' : name, size: DsAvatarSize.l),
          trailing: caret(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DsText.title3(name, maxLines: 1, overflow: TextOverflow.ellipsis),
              DsText.subheadline(
                // Digits stay left to right inside Arabic.
                '\u2066$phone\u2069',
                color: ds.color.globalForegroundSecondary,
              ),
              if (business.isEmpty)
                DsText.subheadline(
                  role,
                  color: ds.color.globalForegroundSecondary,
                ),
            ],
          ),
        ),
        if (business.isNotEmpty)
          DsListItem(
            onTap: onBusinessTap,
            leading: SizedBox(
              width: pictureWidth,
              child: Center(
                heightFactor: 1,
                child: BusinessAvatar(
                  name: business,
                  logoUrl: logoUrl,
                  size: DsAvatarSize.s,
                ),
              ),
            ),
            trailing: onBusinessTap == null ? null : caret(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DsText.body(
                  business,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                DsText.footnote(
                  role,
                  color: ds.color.globalForegroundSecondary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
