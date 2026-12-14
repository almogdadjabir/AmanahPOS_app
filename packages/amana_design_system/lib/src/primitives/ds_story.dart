import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../generated/ds_primitives.g.dart';
import '../theme/ds_context.dart';
import 'ds_pressable.dart';
import 'ds_text.dart';

class DsStory extends StatelessWidget {
  const DsStory.expanded(this.title, {this.image, this.onTap, super.key}) : _isCollapsed = false;

  const DsStory.collapsed(this.title, {this.image, this.onTap, super.key}) : _isCollapsed = true;

  final String title;
  final ImageProvider? image;
  final VoidCallback? onTap;
  final bool _isCollapsed;

  static const double _expandedSize = 100;
  static const double _collapsedSize = 32;
  static const double _ringWidth = 2;
  static const double _captionInset = 10;
  static const double _blurSigma = 4;
  static const double _tintStart = 0.503492;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final size = _isCollapsed ? _collapsedSize : _expandedSize;
    final ShapeBorder Function([BorderSide side]) shapeOf = _isCollapsed
        ? ([side = BorderSide.none]) => CircleBorder(side: side)
        : ([side = BorderSide.none]) => RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(context.ds.radius.lg),
            side: side,
          );
    final photo = _photo();

    return Semantics(
      container: true,
      button: onTap != null,
      image: image != null,
      label: title,
      child: DsPressable(
        onPressed: onTap,
        child: Container(
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(color: ds.brand.brandBackgroundPrimary, shape: shapeOf()),
          foregroundDecoration: ShapeDecoration(
            shape: shapeOf(BorderSide(color: ds.brand.brandForegroundPrimary, width: _ringWidth)),
          ),
          child: _isCollapsed ? photo : _card(ds, photo),
        ),
      ),
    );
  }

  Widget? _photo() {
    final provider = image;
    if (provider == null) return null;
    return Image(
      image: provider,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const SizedBox.expand(),
    );
  }

  Widget _card(DsTokens ds, Widget? photo) {
    final tint = ds.color.globalBackgroundInverseMuted;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (photo != null)
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: _blurSigma,
              sigmaY: _blurSigma,
              tileMode: TileMode.clamp,
            ),
            child: photo,
          ),
        ColoredBox(color: ds.color.shadowDefault),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tint.withValues(alpha: DsOpacity.o0),
                tint,
              ],
              stops: const [_tintStart, 1],
            ),
          ),
        ),
        Positioned(
          left: _captionInset,
          right: _captionInset,
          bottom: DsSpace.xs,
          child: ExcludeSemantics(
            child: DsText.caption2(
              title,
              color: ds.color.globalForegroundOnAccent,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}
