import 'package:flutter/widgets.dart';

/// `Icon` for the primitives themselves. Phosphor glyphs carry
/// `matchTextDirection`, so a bare `Icon` mirrors EVERY glyph in RTL (magnifier,
/// check, info...). This never mirrors unless [mirrorInRtl] is set, which is
/// reserved for direction-bearing glyphs (arrows, carets, chevrons).
class DsPlainIcon extends StatelessWidget {
  const DsPlainIcon(
    this.icon, {
    this.size,
    this.color,
    this.semanticLabel,
    this.shadows,
    this.mirrorInRtl = false,
    super.key,
  });

  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final List<Shadow>? shadows;
  final bool mirrorInRtl;

  @override
  Widget build(BuildContext context) => Icon(
    icon,
    size: size,
    color: color,
    semanticLabel: semanticLabel,
    shadows: shadows,
    // ltr switches the glyph's built-in mirroring off; null defers to the
    // ambient direction, which mirrors the glyph in RTL.
    textDirection: mirrorInRtl ? null : TextDirection.ltr,
  );
}
