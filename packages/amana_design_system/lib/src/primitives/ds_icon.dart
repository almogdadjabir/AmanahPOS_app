import 'package:flutter/widgets.dart';

import '../theme/ds_context.dart';

/// The only way a screen draws a glyph. Pass a `PhosphorIcons*` constant
/// (re-exported from the design-system entry point); size and colour come from
/// tokens, and [mirrorInRtl] flips direction-bearing glyphs (arrows, carets).
/// Without it a glyph never mirrors, whatever its font metadata says.
class DsIcon extends StatelessWidget {
  const DsIcon(
    this.icon, {
    this.size = 24,
    this.color,
    this.mirrorInRtl = false,
    this.semanticLabel,
    super.key,
  });

  final IconData icon;

  /// Design-frame size; scaled with the frame like every other token.
  final double size;
  final Color? color;
  final bool mirrorInRtl;

  /// When null the glyph is decorative and hidden from screen readers.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final edge = ds.space(size);

    Widget glyph = Icon(
      icon,
      size: edge,
      color: color ?? ds.color.globalForegroundPrimary,
      semanticLabel: semanticLabel,
    );
    // Phosphor glyphs carry `matchTextDirection`, so `Icon` already flips them
    // in RTL. Flip once more whenever that natural behaviour is not what the
    // caller asked for, so only direction-bearing glyphs (arrows, carets,
    // `mirrorInRtl`) mirror and a cart or a gear never does.
    final naturallyFlipped = isRtl && icon.matchTextDirection;
    final wantsFlipped = isRtl && mirrorInRtl;
    if (naturallyFlipped != wantsFlipped) {
      glyph = Transform.flip(flipX: true, child: glyph);
    }
    return glyph;
  }
}
