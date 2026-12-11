import 'dart:typed_data';
import 'dart:ui' as ui;

/// Printable dots across the paper: 80 mm = 576, 58 mm = 384 (8 dots per mm).
int receiptDotsFor(int paperMm) => paperMm == 58 ? 384 : 576;

/// Turns the receipt picture into ESC/POS raster bytes (`GS v 0`), so the
/// printer prints exactly what the screen shows, Arabic included. Black is
/// any pixel darker than the threshold; strips of at most 255 rows keep
/// cheap printers happy.
Future<List<int>> encodeReceiptRaster(
  Uint8List png, {
  required int paperMm,
  int threshold = 185,
}) async {
  final dots = receiptDotsFor(paperMm);
  final gray = await _grayAtWidth(png, dots);
  final width = dots;
  final height = gray.length ~/ dots;

  final rowBytes = (width + 7) ~/ 8;
  final out = <int>[0x1B, 0x40]; // ESC @
  const strip = 128; // small strips keep cheap printers' buffers safe
  for (var y0 = 0; y0 < height; y0 += strip) {
    final rows = (y0 + strip > height) ? height - y0 : strip;
    out.addAll([
      0x1D, 0x76, 0x30, 0x00, //
      rowBytes & 0xFF, (rowBytes >> 8) & 0xFF,
      rows & 0xFF, (rows >> 8) & 0xFF,
    ]);
    for (var y = y0; y < y0 + rows; y++) {
      for (var xb = 0; xb < rowBytes; xb++) {
        var b = 0;
        for (var bit = 0; bit < 8; bit++) {
          final x = xb * 8 + bit;
          if (x >= width) continue;
          if (gray[y * width + x] < threshold) b |= 0x80 >> bit;
        }
        out.add(b);
      }
    }
  }
  out
    ..addAll([0x1B, 0x64, 0x03]) // feed 3
    ..addAll([0x1D, 0x56, 0x42, 0x00]); // partial cut
  return out;
}

/// The picture as 8-bit brightness, exactly [dots] wide. A bigger picture is
/// shrunk by averaging every block of pixels (not by skipping pixels), so thin
/// strokes stay solid instead of breaking up; a smaller one is stretched.
/// Transparent counts as paper (white).
Future<Uint8List> _grayAtWidth(Uint8List png, int dots) async {
  var codec = await ui.instantiateImageCodec(png);
  var image = (await codec.getNextFrame()).image;
  if (image.width < dots) {
    image.dispose();
    codec.dispose();
    codec = await ui.instantiateImageCodec(png, targetWidth: dots);
    image = (await codec.getNextFrame()).image;
  }
  final sw = image.width;
  final sh = image.height;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  codec.dispose();
  if (data == null) throw StateError('Could not read the receipt picture.');

  final dh = (sh * dots / sw).round().clamp(1, 1 << 16);
  final out = Uint8List(dots * dh);
  for (var dy = 0; dy < dh; dy++) {
    final y0 = dy * sh ~/ dh;
    final y1 = ((dy + 1) * sh ~/ dh).clamp(y0 + 1, sh);
    for (var dx = 0; dx < dots; dx++) {
      final x0 = dx * sw ~/ dots;
      final x1 = ((dx + 1) * sw ~/ dots).clamp(x0 + 1, sw);
      var sum = 0;
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final i = (y * sw + x) * 4;
          final a = data.getUint8(i + 3);
          sum += a == 0
              ? 255
              : (data.getUint8(i) * 299 +
                        data.getUint8(i + 1) * 587 +
                        data.getUint8(i + 2) * 114) ~/
                    1000;
        }
      }
      out[dy * dots + dx] = sum ~/ ((y1 - y0) * (x1 - x0));
    }
  }
  return out;
}
