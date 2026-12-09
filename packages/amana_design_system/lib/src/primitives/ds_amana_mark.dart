import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../generated/ds_brand.g.dart';
import '../generated/ds_palette.g.dart';
import '../theme/ds_theme.dart';

/// Shared by the splash mark and the sign-in / unlock marks so the mark glides
/// from the launch screen into its place on the next screen.
const dsAmanaMarkHeroTag = 'amana-mark';

/// The Amana mark. The two greens of the artwork swap for the brighter pair
/// of the palette in dark mode.
class DsAmanaMark extends StatelessWidget {
  const DsAmanaMark({this.size = 36, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final mode = DsTheme.of(context).mode;
    final isDark = mode == DsThemeMode.dark || mode == DsThemeMode.darkHc;
    final edge = size;

    return SizedBox.square(
      dimension: edge,
      child: SvgPicture.asset(
        'assets/icons/amana_mark.svg',
        package: 'amana_design_system',
        excludeFromSemantics: true,
        width: edge,
        height: edge,
        colorMapper: isDark ? const _DarkMarkColors() : null,
      ),
    );
  }
}

class _DarkMarkColors extends ColorMapper {
  const _DarkMarkColors();

  // The two fills inside amana_mark.svg.
  static const Color _artLight = Color(0xFF0A574E);
  static const Color _artDark = Color(0xFF04413C);

  @override
  Color substitute(String? id, String elementName, String attributeName, Color color) {
    if (color == _artLight) return DsPalette.amana300;
    if (color == _artDark) return DsPalette.amana500;
    return color;
  }

  @override
  bool operator ==(Object other) => other is _DarkMarkColors;

  @override
  int get hashCode => 0;
}
