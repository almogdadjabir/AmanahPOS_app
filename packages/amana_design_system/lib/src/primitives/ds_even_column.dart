import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class DsEvenColumn extends MultiChildRenderObjectWidget {
  const DsEvenColumn({required this.minHeight, this.gap = 0, super.children, super.key});

  final double minHeight;
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEvenColumn(minHeight: minHeight, gap: gap);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderEvenColumn)
        ..minHeight = minHeight
        ..gap = gap;
}

class _EvenParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEvenColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EvenParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EvenParentData> {
  _RenderEvenColumn({required double minHeight, required double gap})
    : _minHeight = minHeight,
      _gap = gap;

  double _minHeight;
  set minHeight(double v) {
    if (v == _minHeight) return;
    _minHeight = v;
    markNeedsLayout();
  }

  double _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EvenParentData) child.parentData = _EvenParentData();
  }

  @override
  void performLayout() {
    final w = constraints.maxWidth;
    final childConstraints = BoxConstraints.tightFor(width: w);
    var content = 0.0;
    var n = 0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(childConstraints, parentUsesSize: true);
      content += c.size.height;
      n++;
    }
    content += _gap * math.max(0, n - 1);
    final slot = n == 0 ? 0.0 : math.max(0.0, _minHeight - content) / (n + 1);
    var y = slot;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      (c.parentData! as _EvenParentData).offset = Offset(0, y);
      y += c.size.height + _gap + slot;
    }
    size = constraints.constrain(Size(w, math.max(_minHeight, content)));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
