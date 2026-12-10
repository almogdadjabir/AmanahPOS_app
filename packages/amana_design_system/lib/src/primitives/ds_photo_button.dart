import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../generated/ds_palette.g.dart';
import '../theme/ds_context.dart';
import 'ds_backdrop_perf.dart';
import 'ds_icon.dart';
import 'ds_pressable.dart';

/// A round picture that can be replaced: a blurred strip with a camera along
/// its bottom edge says "tap me" while the picture stays readable. [child] is
/// the picture, usually a [DsAvatar].
class DsPhotoButton extends StatelessWidget {
  const DsPhotoButton({
    required this.child,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  });

  final Widget child;
  final String semanticLabel;
  final VoidCallback onPressed;

  static const double _strip = 32;
  static const double _glyph = 18;
  static const double _blur = 8;
  // Dark enough for a white glyph on a white logo.
  static const double _shade = 0.45;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      onTap: onPressed,
      excludeSemantics: true,
      child: DsPressable(
        onPressed: onPressed,
        child: ClipOval(
          child: Stack(
            children: [
              child,
              Positioned(left: 0, right: 0, bottom: 0, height: ds.space(_strip), child: _strips()),
            ],
          ),
        ),
      ),
    );
  }

  /// Phones that cannot keep up with blur get the shade alone.
  Widget _strips() {
    DsBackdropPerformance.ensureWatching();
    final shade = ColoredBox(
      color: const Color(0xFF000000).withValues(alpha: _shade),
      child: const Center(
        child: DsIcon(PhosphorIconsFill.camera, size: _glyph, color: DsPalette.baseWhite),
      ),
    );
    if (DsBackdropPerformance.degraded) return shade;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
        child: shade,
      ),
    );
  }
}
