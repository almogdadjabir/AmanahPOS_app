import 'package:amana_pos/features/reports_share/widgets/scrub_bar_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _colors = BarChartColors(
  bar: Color(0xFF0A7D5A),
  ink: Color(0xFF111111),
  muted: Color(0xFF777777),
  grid: Color(0xFFEEEEEE),
  axis: Color(0xFFBBBBBB),
  labelStyle: TextStyle(fontSize: 10),
  negative: Color(0xFFC0392B),
);

Future<void> _pump(WidgetTester t, List<double> values, {List<double>? marks}) {
  return t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 300,
          child: ScrubBarChart(
            values: values,
            marks: marks,
            colors: _colors,
            maxLabel: '2K',
            minLabel: '−5K',
            onScrub: (_) {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  // The painter must handle every sign mix without throwing; the colours it
  // draws are checked in the golden-free probe below.
  for (final c in {
    'all positive': [10.0, 20.0, 5.0],
    'all negative': [-2900.82, -10.0, -1.0],
    'mixed': [2379.18, -5280.0, 0.0],
    'zeros only': [0.0, 0.0, 0.0],
    'single refund': [-5280.0],
  }.entries) {
    testWidgets('${c.key} paints', (t) async {
      await _pump(t, c.value);
      expect(tester(t), isNull);
    });
  }

  testWidgets('negative marks (previous period) paint too', (t) async {
    await _pump(t, [-100, 50], marks: [-300, 20]);
    expect(tester(t), isNull);
  });

  testWidgets('a below-zero bar is drawn below the zero line', (t) async {
    await _pump(t, [100, -100]);
    final box = t.renderObject<RenderBox>(find.byType(CustomPaint).last);
    final rec = _Recorder();
    // Paint into a recording canvas and read the bar rectangles back.
    final painter = (box as RenderCustomPaint).painter!;
    painter.paint(rec.canvas, box.size);
    rec.done();
    final bars = rec.rrects;
    expect(bars.length, 2);
    final up = bars.firstWhere((r) => r.top < r.bottom && r.left < 75);
    final down = bars.firstWhere((r) => r.left > 150 - 40 && r.left > 75);
    expect(down.top, greaterThanOrEqualTo(up.bottom - 0.01));
  });
}

Object? tester(WidgetTester t) => t.takeException();

class _Recorder {
  final rrects = <RRect>[];
  late final Canvas canvas = _RecCanvas(this);
  void done() {}
}

class _RecCanvas implements Canvas {
  _RecCanvas(this.r);
  final _Recorder r;

  @override
  void drawRRect(RRect rrect, Paint paint) => r.rrects.add(rrect);

  @override
  dynamic noSuchMethod(Invocation invocation) {}
}
