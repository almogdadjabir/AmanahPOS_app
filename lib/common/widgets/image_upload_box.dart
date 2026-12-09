import 'dart:io';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/services/image/app_image_picker.dart';
import 'package:amana_pos/common/widgets/permission_required_sheet.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';

class ImageUploadBox extends StatelessWidget {
  final PickedAppImage? pickedImage;
  final String? imageUrl;
  final String title;
  final String subtitle;
  final ValueChanged<PickedAppImage?> onChanged;

  const ImageUploadBox({
    super.key,
    required this.pickedImage,
    required this.imageUrl,
    required this.title,
    required this.subtitle,
    required this.onChanged,
  });

  static const double _boxHeight = 154;
  static const double _clearSize = 34;

  /// Opens the gallery / camera chooser (with permission handling) without
  /// the box UI, for screens that draw their own photo tile.
  static void showPicker(
    BuildContext context,
    ValueChanged<PickedAppImage?> onChanged,
  ) {
    ImageUploadBox(
      pickedImage: null,
      imageUrl: null,
      title: '',
      subtitle: '',
      onChanged: onChanged,
    )._showPickerActions(context);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final hasLocalImage = pickedImage != null;
    final hasRemoteImage = imageUrl?.trim().isNotEmpty == true;
    final hasImage = hasLocalImage || hasRemoteImage;
    final radius = BorderRadius.circular(ds.radius.lg);

    return DsPressable(
      onPressed: () => _showPickerActions(context),
      child: Container(
        height: ds.space(_boxHeight),
        width: double.infinity,
        decoration: BoxDecoration(
          color: ds.color.globalBackgroundMuted,
          borderRadius: radius,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasLocalImage)
              Image.file(File(pickedImage!.path), fit: BoxFit.cover)
            else if (hasRemoteImage)
              Image.network(
                imageUrl!.trim(),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    _PlaceholderContent(title: title, subtitle: subtitle),
              )
            else
              _PlaceholderContent(title: title, subtitle: subtitle),
            if (hasImage)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        ds.color.overlayScrimClear,
                        // `overlayScrim` is opaque; a photo needs a tint.
                        DsPalette.gray975.withValues(alpha: DsOpacity.o60),
                      ],
                    ),
                  ),
                ),
              ),
            if (hasImage)
              PositionedDirectional(
                start: ds.space.sm,
                end: ds.space.sm,
                bottom: ds.space.sm,
                child: Row(
                  children: [
                    Expanded(
                      child: DsText.footnote(
                        hasLocalImage
                            ? tr.imgNewImageSelected
                            : tr.imgCurrentImage,
                        color: ds.color.globalForegroundOnAccent,
                      ),
                    ),
                    DsPill(tr.imgChange, tone: DsPillTone.muted),
                  ],
                ),
              ),
            if (hasImage)
              PositionedDirectional(
                top: ds.space.xs,
                end: ds.space.xs,
                child: DsPressable(
                  onPressed: () => onChanged(null),
                  child: Container(
                    width: ds.space(_clearSize),
                    height: ds.space(_clearSize),
                    decoration: BoxDecoration(
                      color: DsPalette.gray975.withValues(
                        alpha: DsOpacity.o60,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: DsIcon(
                        PhosphorIconsRegular.x,
                        size: 18,
                        color: ds.color.globalForegroundOnAccent,
                        semanticLabel: tr.imgRemoveImage,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showPickerActions(BuildContext context) {
    showAdaptivePanel<void>(
      context,
      builder: (sheetContext) {
        return DsList(
          children: [
            DsListItem(
              leading: DsListLeading.glyph(PhosphorIconsRegular.images),
              trailing: const DsListTrailing(
                variant: DsListTrailingVariant.chevron,
              ),
              onTap: () async {
                Navigator.of(sheetContext).pop();

                final result = await AppImagePicker.pickFromGallery();

                if (!context.mounted) return;

                if (result.isSuccess) {
                  onChanged(result.image);
                  return;
                }

                await _handlePickFailure(
                  context,
                  result.failureReason,
                  source: _ImageSourceType.gallery,
                );
              },
              child: DsListText.oneLine(context.tr.imgChooseFromGallery),
            ),
            DsListItem(
              leading: DsListLeading.glyph(PhosphorIconsRegular.camera),
              trailing: const DsListTrailing(
                variant: DsListTrailingVariant.chevron,
              ),
              onTap: () async {
                Navigator.of(sheetContext).pop();

                final result = await AppImagePicker.pickFromCamera();

                if (!context.mounted) return;

                if (result.isSuccess) {
                  onChanged(result.image);
                  return;
                }

                await _handlePickFailure(
                  context,
                  result.failureReason,
                  source: _ImageSourceType.camera,
                );
              },
              child: DsListText.oneLine(context.tr.imgTakePhoto),
            ),
          ],
        );
      },
    );
  }
}

class _PlaceholderContent extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PlaceholderContent({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;

    return Padding(
      padding: EdgeInsets.all(ds.space.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: ds.space.xs,
        children: [
          DsBeautifulIcon(
            PhosphorIconsRegular.image,
            tone: DsBeautifulIconTone.brand,
          ),
          DsText.subheadline(title),
          DsText.footnote(
            subtitle,
            align: TextAlign.center,
            color: ds.color.globalForegroundSecondary,
          ),
        ],
      ),
    );
  }
}

enum _ImageSourceType { gallery, camera }

Future<void> _handlePickFailure(
  BuildContext context,
  ImagePickFailureReason? reason, {
  required _ImageSourceType source,
}) async {
  if (reason == null || reason == ImagePickFailureReason.cancelled) {
    return;
  }

  final isCamera = source == _ImageSourceType.camera;
  final tr = context.tr;

  if (reason == ImagePickFailureReason.permissionDenied) {
    GlobalSnackBar.showError(
      message: isCamera
          ? tr.imgCameraPermissionRequired
          : tr.imgPhotoPermissionRequired,
    );
    return;
  }

  if (reason == ImagePickFailureReason.permissionPermanentlyDenied ||
      reason == ImagePickFailureReason.permissionRestricted) {
    await showPermissionRequiredSheet(
      context,
      title: isCamera
          ? tr.imgCameraAccessNeededTitle
          : tr.imgPhotoAccessNeededTitle,
      message: isCamera
          ? tr.imgCameraAccessNeededMessage
          : tr.imgPhotoAccessNeededMessage,
    );
    return;
  }

  GlobalSnackBar.showError(message: tr.imgPickerFailed);
}
