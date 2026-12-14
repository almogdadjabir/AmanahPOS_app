import 'package:amana_design_system/amana_design_system.dart';
import 'package:flutter/widgets.dart';

class DsTokens {
  const DsTokens(this._theme, this._brand, this.strings, this.metrics);

  final DsTheme _theme;
  final DsBrand _brand;
  final DsStrings strings;
  final DsMetrics metrics;

  DsColors get color => _theme.color;

  DsLayers get layers => DsLayers(_theme.mode);

  // Frame-scaled spacing: `context.ds.space.md`, or `context.ds.space(12)`.
  DsScaledSpace get space => DsScaledSpace(metrics);

  // Frame-scaled corner radii: `context.ds.radius.lg`.
  DsScaledRadius get radius => DsScaledRadius(metrics);

  // Type scaled to the frame. Prefer this over [DsTextStyles] read directly.
  DsTextStyles get text => _theme.text.scaled(metrics);
  DsBrandColors get brand => DsBrandColors.table[_brand]![_theme.mode]!;
}

extension DsContext on BuildContext {
  DsTokens get ds => DsTokens(
    DsTheme.of(this),
    DsBrandScope.of(this),
    DsStringsScope.of(this),
    DsMetrics.of(this),
  );

  double dp(double value) => DsMetrics.of(this).dp(value);
}
