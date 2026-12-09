import 'package:flutter/widgets.dart';

class DsGap extends StatelessWidget {
  const DsGap.v(this.size, {super.key}) : _vertical = true;
  const DsGap.h(this.size, {super.key}) : _vertical = false;

  final double size;
  final bool _vertical;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: _vertical ? size : null, width: _vertical ? null : size);
}
