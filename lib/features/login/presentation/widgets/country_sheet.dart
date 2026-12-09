import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/login/domain/login_country.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

String countryName(AppLocalizations tr, LoginCountry c) => switch (c) {
  LoginCountry.sudan => tr.countrySudan,
  LoginCountry.uae => tr.countryUae,
};

/// Bottom sheet to pick the sign-in country. Resolves to the choice, or null.
Future<LoginCountry?> showCountrySheet(
  BuildContext context, {
  required LoginCountry selected,
}) {
  return showDsSheet<LoginCountry>(
    context,
    builder: (ctx) {
      final tr = ctx.tr;

      return DsOverlay(
        title: tr.countryTitle,
        trailing: DsButton.neutral(
          onPressed: () => Navigator.of(ctx).pop(),
          icon: PhosphorIconsRegular.x,
          semanticLabel: tr.close,
          size: DsButtonSize.md,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: ctx.ds.space.md),
          child: DsList(
            isTransparent: true,
            hasDivider: true,
            children: [
              for (final c in LoginCountry.values)
                DsListItem(
                  onTap: () => Navigator.of(ctx).pop(c),
                  leading: DsListLeading.glyphChild(DsText.title3(c.flag)),
                  trailing: DsListTrailing(
                    variant: DsListTrailingVariant.radio,
                    selected: c == selected,
                  ),
                  child: DsListText.oneLine(
                    '${countryName(tr, c)}  ${c.dialCode}',
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
