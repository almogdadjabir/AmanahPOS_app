import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/ds_context.dart';
import '../theme/ds_layers.dart';
import '../theme/ds_effects.dart';

enum _Variant { card, art, glyph }

class DsLogoMark extends StatelessWidget {
  const DsLogoMark({this.size = _size, super.key}) : _variant = _Variant.card, color = null;

  const DsLogoMark.art({this.size = _artSize, super.key}) : _variant = _Variant.art, color = null;

  const DsLogoMark.glyph({required this.size, required Color this.color, super.key})
    : _variant = _Variant.glyph;

  final double size;
  final Color? color;
  final _Variant _variant;

  static const double _size = 100;
  static const double _artSize = 72;
  static const double _radius = 30;
  static const double _markWidth = 58.73;
  static const double _markHeight = 66.67;
  static const double _glyphAspect = 285.91 / 296.44;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final edge = ds.space(size);

    if (_variant == _Variant.art) {
      return SizedBox(
        width: edge,
        height: edge,
        child: SvgPicture.asset(
          'assets/icons/amana_mark.svg',
          excludeFromSemantics: true,
          package: 'amana_design_system',
          fit: BoxFit.contain,
        ),
      );
    }

    if (_variant == _Variant.glyph) {
      return SvgPicture.asset(
        'assets/icons/amana_mark.svg',
        excludeFromSemantics: true,
        package: 'amana_design_system',
        height: edge,
        width: edge * _glyphAspect,
        colorFilter: ColorFilter.mode(color!, BlendMode.srcIn),
      );
    }

    final k = edge / _size;

    return Container(
      width: edge,
      height: edge,
      decoration: ShapeDecoration(
        color: ds.color.globalBackgroundElevated,
        shadows: DsEffects.shadowLogo(k),
        shape: DsShape.adaptive(borderRadius: BorderRadius.circular(_radius * k)),
      ),
      child: Center(
        child: SizedBox(
          width: _markWidth * k,
          height: _markHeight * k,
          child: SvgPicture.asset(
            'assets/icons/amana_mark.svg',
            excludeFromSemantics: true,
            package: 'amana_design_system',
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
