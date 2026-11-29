import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:amana_pos/widgets/app_sheet.dart';
import 'package:amana_pos/widgets/app_sheet_list.dart';
import 'package:amana_pos/widgets/login_country.dart';
import 'package:flutter/material.dart';

String countryName(AppLocalizations tr, LoginCountry c) => switch (c) {
  LoginCountry.sudan => tr.countrySudan,
  LoginCountry.uae => tr.countryUae,
};

/// Bottom sheet to pick the sign-in country. Resolves to the choice, or null.
Future<LoginCountry?> showCountrySheet(
  BuildContext context, {
  required LoginCountry selected,
}) {
  return showAppSheet<LoginCountry>(
    context,
    builder: (ctx) {
      final tr = ctx.tr;

      return AppSheet(
        title: tr.countryTitle,
        keyboardSafe: false,
        child: AppSheetList(
          children: [
            for (final c in LoginCountry.values)
              AppSheetRow(
                title: countryName(tr, c),
                leading: Text(c.flag, style: const TextStyle(fontSize: 24)),
                value: c.dialCode,
                valueTextDirection: TextDirection.ltr,
                selected: c == selected,
                onTap: () => Navigator.of(ctx).pop(c),
              ),
          ],
        ),
      );
    },
  );
}
