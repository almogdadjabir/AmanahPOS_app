import 'dart:io';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/services/image/app_image_picker.dart';
import 'package:amana_pos/core/offline/presentation/widgets/offline_cached_image.dart';
import 'package:flutter/widgets.dart';

/// Top bar of a full-screen form: Cancel at the start, centred title, Save at
/// the end. Save is dim while [onSave] is null and shows a spinner while
/// [saving].
class FormNavBar extends StatelessWidget {
  final String title;
  final VoidCallback onCancel;
  final VoidCallback? onSave;
  final bool saving;

  const FormNavBar({
    super.key,
    required this.title,
    required this.onCancel,
    required this.onSave,
    this.saving = false,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return DsNavBar(
      title: title,
      leading: DsButton.neutral(
        label: tr.cancel,
        size: DsButtonSize.md,
        onPressed: onCancel,
      ),
      trailing: DsButton.primary(
        label: tr.save,
        size: DsButtonSize.md,
        isLoading: saving,
        onPressed: saving ? null : onSave,
      ),
    );
  }
}

/// Centred photo tile: dashed with a camera while empty, the image once
/// chosen. Tapping opens the gallery / camera chooser.
class FormPhotoTile extends StatelessWidget {
  final PickedAppImage? picked;
  final String? imageUrl;
  final VoidCallback onTap;

  /// The edited entity's id: its staged (not yet uploaded) image shows
  /// when there is no new pick (Task 6). Null for a new product/category.
  final String? productId;

  /// `product` or `category` (Task 7: the category form reuses the tile).
  final String entityType;

  const FormPhotoTile({
    super.key,
    required this.picked,
    required this.imageUrl,
    required this.onTap,
    this.productId,
    this.entityType = 'product',
  });

  @override
  Widget build(BuildContext context) {
    final hasUrl = imageUrl?.trim().isNotEmpty == true;
    final hasId = productId?.isNotEmpty == true;
    final hasImage = picked != null || hasUrl;

    final ds = context.ds;
    final side = ds.space(104);

    return Center(
      child: DsPressable(
        onPressed: onTap,
        child: SizedBox(
          width: side,
          height: side,
          child: hasImage || hasId
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(ds.radius.xl2),
                  child: picked != null
                      ? Image.file(File(picked!.path), fit: BoxFit.cover)
                      : OfflineCachedImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          entityType: entityType,
                          entityId: productId,
                          // No url and nothing staged: the empty tile.
                          errorWidget: hasUrl ? null : _emptyTile(context),
                        ),
                )
              : _emptyTile(context),
        ),
      ),
    );
  }

  Widget _emptyTile(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    return CustomPaint(
      painter: _DashedRRectPainter(
        color: ds.color.globalForegroundDisabled,
        radius: ds.radius.xl2,
        fill: ds.color.globalBackgroundElevated,
        stroke: ds.space(1.5),
        dash: ds.space(6),
        gap: ds.space(4),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DsIcon(
              PhosphorIconsRegular.camera,
              size: 30,
              color: ds.brand.brandForegroundPrimary,
            ),
            DsGap.v(ds.space.xs2),
            DsText.footnote(
              tr.pfAddPhoto,
              color: ds.brand.brandForegroundPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final Color fill;
  final double radius;
  final double stroke;
  final double dash;
  final double gap;

  const _DashedRRectPainter({
    required this.color,
    required this.fill,
    required this.radius,
    required this.stroke,
    required this.dash,
    required this.gap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(rrect, Paint()..color = fill);

    final path = Path()..addRRect(rrect.deflate(stroke / 2));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      old.color != color ||
      old.fill != fill ||
      old.radius != radius ||
      old.stroke != stroke ||
      old.dash != dash ||
      old.gap != gap;
}

/// "More details" / "Fewer details" row with a caret that flips.
class FormDisclosureRow extends StatelessWidget {
  final bool expanded;
  final VoidCallback onTap;

  const FormDisclosureRow({
    super.key,
    required this.expanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: DsButton.ghost(
        label: expanded ? tr.pfFewerDetails : tr.pfMoreDetails,
        icon: expanded
            ? PhosphorIconsBold.caretUp
            : PhosphorIconsBold.caretDown,
        iconPosition: DsIconPosition.trailing,
        onPressed: onTap,
      ),
    );
  }
}
