import 'package:flutter/material.dart';

import '../generated/ds_brand.g.dart';
import '../generated/ds_semantic.g.dart';
import '../generated/ds_typography.g.dart';
import 'ds_type_scale.dart';

@immutable
class DsTheme extends ThemeExtension<DsTheme> {
  const DsTheme({required this.mode, required this.scale});

  final DsThemeMode mode;
  final DsTypeScale scale;

  DsColors get color => switch (mode) {
    DsThemeMode.light => DsColors.light,
    DsThemeMode.dark => DsColors.dark,
    DsThemeMode.lightHc => DsColors.lightHc,
    DsThemeMode.darkHc => DsColors.darkHc,
  };

  DsTextStyles get text => switch ((scale, mode)) {
    (DsTypeScale.large, DsThemeMode.dark || DsThemeMode.darkHc) => DsTextStyles.largeDark,
    (DsTypeScale.large, _) => DsTextStyles.large,
    (_, DsThemeMode.dark || DsThemeMode.darkHc) => DsTextStyles.regularDark,
    _ => DsTextStyles.regular,
  };

  static DsTheme of(BuildContext context) {
    final theme = Theme.of(context).extension<DsTheme>();
    if (theme == null) {
      throw FlutterError(
        'No DsTheme found. Add DsTheme to ThemeData.extensions — see DsMaterialBridge.',
      );
    }
    return theme;
  }

  @override
  DsTheme copyWith({DsThemeMode? mode, DsTypeScale? scale}) =>
      DsTheme(mode: mode ?? this.mode, scale: scale ?? this.scale);

  // Token sets are discrete, so snap rather than blend halfway.
  @override
  DsTheme lerp(covariant DsTheme? other, double t) => other == null || t < 0.5 ? this : other;
}
