import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/catalog_sync_marks.dart';
import 'package:flutter/widgets.dart';

/// Small "Not synced" / "Sync failed" pill of a catalog row (product,
/// category, vendor), same look as the sales history pills. Nothing for a
/// synced row.
class CatalogSyncPill extends StatelessWidget {
  final CatalogSyncMark mark;

  const CatalogSyncPill({super.key, required this.mark});

  @override
  Widget build(BuildContext context) {
    if (mark == CatalogSyncMark.synced) return const SizedBox.shrink();
    final tr = context.tr;
    final failed = mark == CatalogSyncMark.failed;
    return DsBadge.large(
      failed ? tr.shPillSyncFailed : tr.shPillNotSynced,
      key: ValueKey('catalog-sync-${mark.name}'),
      type: failed ? DsBadgeType.negative : DsBadgeType.neutral,
      state: DsBadgeState.secondary,
      icon: failed ? PhosphorIconsRegular.warning : PhosphorIconsRegular.clock,
    );
  }
}
