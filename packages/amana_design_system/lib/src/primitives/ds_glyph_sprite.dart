import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

@immutable
class DsGlyphSprite {
  const DsGlyphSprite.asset(String assetName, {String? package})
    : _asset = assetName,
      _package = package,
      _icon = null;

  const DsGlyphSprite.icon(IconData icon) : _asset = null, _package = null, _icon = icon;

  static const DsGlyphSprite logo = DsGlyphSprite.asset(
    'assets/icons/amana_mark.svg',
    package: 'amana_design_system',
  );

  final String? _asset;
  final String? _package;
  final IconData? _icon;

  Object get _key => _asset ?? _icon!.codePoint;

  @override
  bool operator ==(Object other) =>
      other is DsGlyphSprite &&
      other._asset == _asset &&
      other._package == _package &&
      other._icon?.codePoint == _icon?.codePoint;

  @override
  int get hashCode => Object.hash(_asset, _package, _icon?.codePoint);
}

abstract final class DsGlyphSpriteCache {
  static const int resolution = 128;

  static final Map<Object, ui.Image> _ready = {};
  static final Map<Object, Future<ui.Image?>> _pending = {};

  static ui.Image? peek(DsGlyphSprite sprite) => _ready[sprite._key];

  static Future<ui.Image?> resolve(DsGlyphSprite sprite) {
    final key = sprite._key;
    final done = _ready[key];
    if (done != null) return Future.value(done);
    return _pending.putIfAbsent(key, () async {
      try {
        final image = await _rasterise(sprite);
        if (image != null) _ready[key] = image;
        return image;
      } catch (_) {
        return null;
      } finally {
        _pending.remove(key);
      }
    });
  }

  static Future<ui.Image?> _rasterise(DsGlyphSprite sprite) async {
    const size = resolution;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final bounds = Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble());

    canvas.saveLayer(bounds, Paint());

    final icon = sprite._icon;
    if (icon != null) {
      final painter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon.codePoint),
          style: TextStyle(
            fontSize: size.toDouble(),
            fontFamily: icon.fontFamily,
            package: icon.fontPackage,
            color: const Color(0xFFFFFFFF),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset((size - painter.width) / 2, (size - painter.height) / 2));
    } else {
      final info = await vg.loadPicture(
        SvgAssetLoader(sprite._asset!, packageName: sprite._package),
        null,
      );
      final src = info.size;
      if (src.isEmpty) {
        canvas.restore();
        recorder.endRecording().dispose();
        return null;
      }
      final scale = size / (src.width > src.height ? src.width : src.height);
      canvas.save();
      canvas.translate((size - src.width * scale) / 2, (size - src.height * scale) / 2);
      canvas.scale(scale);
      canvas.drawPicture(info.picture);
      canvas.restore();
      info.picture.dispose();
      canvas.drawRect(
        bounds,
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..blendMode = BlendMode.srcIn,
      );
    }

    canvas.restore();
    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    picture.dispose();
    return image;
  }

  static void clearForTest() {
    for (final image in _ready.values) {
      image.dispose();
    }
    _ready.clear();
    _pending.clear();
  }
}
