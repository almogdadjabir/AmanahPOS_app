import 'dart:io';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/common/services/image/app_image_picker.dart';
import 'package:amana_pos/common/widgets/image_upload_box.dart';
import 'package:amana_pos/features/business/presentation/widgets/business_avatar.dart';
import 'package:flutter/widgets.dart';

/// The logo as a contact photo: a circle with a text button under it.
class BusinessLogoField extends StatelessWidget {
  final String name;
  final String? logoUrl;
  final PickedAppImage? picked;
  final ValueChanged<PickedAppImage?> onChanged;

  const BusinessLogoField({
    super.key,
    required this.name,
    required this.logoUrl,
    required this.picked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final image = picked;
    final hasLogo = image != null || (logoUrl?.trim().isNotEmpty ?? false);
    void pick() => ImageUploadBox.showPicker(context, onChanged);

    return Column(
      spacing: ds.space(4),
      children: [
        // The button below says what this does; one control for readers.
        ExcludeSemantics(
          child: DsPressable(
            onPressed: pick,
            child: image != null
                ? DsAvatar(
                    name,
                    image: FileImage(File(image.path)),
                    size: DsAvatarSize.xxxl,
                  )
                : BusinessAvatar(
                    name: name,
                    logoUrl: logoUrl,
                    size: DsAvatarSize.xxxl,
                  ),
          ),
        ),
        DsButton.ghost(
          label: hasLogo ? tr.bsLogoChange : tr.bsLogoAdd,
          onPressed: pick,
        ),
        DsText.footnote(
          tr.bsLogoHint,
          align: TextAlign.center,
          color: ds.color.globalForegroundSecondary,
        ),
      ],
    );
  }
}
