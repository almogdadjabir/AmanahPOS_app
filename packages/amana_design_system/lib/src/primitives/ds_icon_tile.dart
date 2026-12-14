import 'package:flutter/widgets.dart';

import '../generated/ds_palette.g.dart';
import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import 'ds_icon.dart';

/// One colour per tile, so every row of a screen can have its own.
enum DsIconTileTone {
  blue,
  sky,
  teal,
  mint,
  green,
  yellow,
  orange,
  red,
  pink,
  violet,
  indigo,
  brown,
  gray,
  graphite,
  brand,
}

/// A settings-row icon the way iOS draws it: a small solid rounded square
/// with a filled glyph on it. Pass a `PhosphorIconsFill` glyph.
class DsIconTile extends StatelessWidget {
  const DsIconTile(this.icon, {required this.tone, super.key});

  final IconData icon;
  final DsIconTileTone tone;

  static const double _edge = 30;
  static const double _corner = 7;
  static const double _glyph = 19;

  // The token palette has no indigo ramp.
  static const Color _indigo = Color(0xFF4338CA);

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final color = ds.color;
    final fill = switch (tone) {
      DsIconTileTone.blue => color.systemInfoBackgroundPrimary,
      DsIconTileTone.sky => color.accentSkyBackgroundPrimary,
      DsIconTileTone.teal => color.accentTealBackgroundPrimary,
      DsIconTileTone.mint => color.accentMintBackgroundPrimary,
      DsIconTileTone.green => color.systemPositiveBackgroundPrimary,
      DsIconTileTone.yellow => color.accentYellowBackgroundPrimary,
      DsIconTileTone.orange => color.accentOrangeBackgroundPrimary,
      DsIconTileTone.red => color.systemNegativeBackgroundPrimary,
      DsIconTileTone.pink => color.accentPinkBackgroundPrimary,
      DsIconTileTone.violet => color.accentVioletBackgroundPrimary,
      DsIconTileTone.indigo => _indigo,
      DsIconTileTone.brown => color.accentBrownBackgroundPrimary,
      DsIconTileTone.gray => DsPalette.gray600,
      DsIconTileTone.graphite => DsPalette.gray800,
      DsIconTileTone.brand => ds.brand.brandBackgroundPrimary,
    };
    // The fixed fills stay dark in every theme, so their glyph stays white.
    final onFill = switch (tone) {
      DsIconTileTone.indigo ||
      DsIconTileTone.gray ||
      DsIconTileTone.graphite => DsPalette.baseWhite,
      _ => color.globalForegroundOnAccent,
    };

    return ExcludeSemantics(
      child: Container(
        width: ds.space(_edge),
        height: ds.space(_edge),
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: fill,
          shape: DsShape.adaptive(borderRadius: BorderRadius.circular(ds.space(_corner))),
        ),
        child: DsIcon(icon, size: _glyph, color: onFill),
      ),
    );
  }
}
