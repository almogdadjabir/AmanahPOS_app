// The loader's resting frame must land exactly on Figma 4982:122053: muted
// dots centred at x 16.5 and 86.5 with r7.5, the brand dot at 51.5 with r13.5,
// all on the 35.5 baseline of a 103x72 box.
//
// The wrap is the part worth guarding. Dots march one slot rightward per step
// and the one running off the right edge fades out while its partner fades in
// from the left, so the frame at the end of a step must be pixel-identical to
// the frame at the start. Nothing here may call pumpAndSettle — the loop never
// ends by design.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const double _baseline = 35.5;
const double _leftSlot = 16.5;
const double _centreSlot = 51.5;
const double _rightSlot = 86.5;
const double _restRadius = 7.5;
const double _heroRadius = 13.5;

/// One slot-to-slot glide. See `DsDotLoader`.
const Duration _step = Duration(milliseconds: 800);
const Duration _midHop = Duration(milliseconds: 200);

final Color _brand =
    DsBrandColors.table[DsBrand.amana]![DsThemeMode.light]!.brandBackgroundPrimary;
final Color _track = DsColors.light.globalBackgroundMuted;
const Color _empty = Color(0x00000000);

Widget _host({bool reduceMotion = false}) => MaterialApp(
  theme: dsThemeData(mode: DsThemeMode.light, scale: DsTypeScale.regular),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: const DsScaleScope.fixed(child: Center(child: DsDotLoader()), scale: 1),
  ),
);

/// The loader's own layer, so anything painted behind it stays out of the read.
Future<_Pixels> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.descendant(of: find.byType(DsDotLoader), matching: find.byType(RepaintBoundary)),
  );

  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!;
  });

  return _Pixels(bytes!, boundary.size.width.round());
}

class _Pixels {
  const _Pixels(this.data, this.width);

  final ByteData data;
  final int width;

  Color at(double x, double y) {
    final offset = (y.floor() * width + x.floor()) * 4;
    return Color.fromARGB(
      data.getUint8(offset + 3),
      data.getUint8(offset),
      data.getUint8(offset + 1),
      data.getUint8(offset + 2),
    );
  }

  Uint8List get bytes => data.buffer.asUint8List();
}

void main() {
  testWidgets('the resting frame sits on the Figma slots', (tester) async {
    await tester.pumpWidget(_host(reduceMotion: true));
    await tester.pump(_step);

    final pixels = await _capture(tester);

    expect(pixels.width, 103, reason: 'box keeps the 103:72 ratio');
    expect(pixels.at(_leftSlot, _baseline), _track);
    expect(pixels.at(_centreSlot, _baseline), _brand);
    expect(pixels.at(_rightSlot, _baseline), _track);

    // Radii, read just inside and just outside each edge.
    expect(pixels.at(_centreSlot + _heroRadius - 1.5, _baseline), _brand);
    expect(pixels.at(_centreSlot + _heroRadius + 1.5, _baseline), _empty);
    expect(pixels.at(_leftSlot + _restRadius - 1.5, _baseline), _track);
    expect(pixels.at(_leftSlot + _restRadius + 1.5, _baseline), _empty);
  });

  testWidgets('one full step returns to the resting frame', (tester) async {
    await tester.pumpWidget(_host());
    final resting = await _capture(tester);

    await tester.pump(_step);
    final looped = await _capture(tester);

    expect(looped.bytes, resting.bytes, reason: 'the wrap must not show a seam');
  });

  testWidgets('the dots move between slots mid-hop', (tester) async {
    await tester.pumpWidget(_host());
    final resting = await _capture(tester);

    await tester.pump(_midHop);
    final hopping = await _capture(tester);

    expect(hopping.bytes, isNot(resting.bytes));
    expect(
      hopping.at(_centreSlot, _baseline),
      isNot(_brand),
      reason: 'the hero has left the centre slot',
    );
  });

  testWidgets('reduced motion holds a single frame', (tester) async {
    await tester.pumpWidget(_host(reduceMotion: true));
    final first = await _capture(tester);

    await tester.pump(_midHop);
    final later = await _capture(tester);

    expect(later.bytes, first.bytes);
  });
}
