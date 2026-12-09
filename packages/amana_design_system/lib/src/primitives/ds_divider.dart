import 'package:flutter/material.dart';

import '../theme/ds_context.dart';

class DsDivider extends StatelessWidget {
  const DsDivider({this.height = 1, super.key}) : _isDashed = false;

  const DsDivider.dashed({super.key}) : height = 1, _isDashed = true;

  final double height;
  final bool _isDashed;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    if (!_isDashed) {
      return Divider(color: ds.color.globalBackgroundMuted, height: height, thickness: 1);
    }

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _DashPainter(color: ds.color.globalForegroundDisabled)),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter({required this.color});

  final Color color;

  static const double _dash = 5;
  static const double _gap = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += _dash + _gap) {
      final end = x + _dash < size.width ? x + _dash : size.width;
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}
