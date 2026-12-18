import 'dart:ui' show Color;

/// Everything a shared report page shows, already formatted as text. The
/// page never reads the database or the translations: each report builds
/// one of these (so the picture is the same on every phone, and a cashier's
/// copy simply has no money rows).
class ReportShareDoc {
  const ReportShareDoc({
    required this.businessName,
    required this.title,
    required this.rangeLabel,
    required this.updatedText,
    this.footerText = 'Powered by AmanaPOS',
    this.headlineLabel,
    this.headlineValue,
    this.headlineUnit,
    this.deltaText,
    this.deltaUp,
    this.subLine,
    this.chart,
    this.insights = const [],
    this.stacked,
    this.sections = const [],
    this.isRtl = false,
    this.fileSlug = 'report',
  });

  final String businessName;
  final String title;
  final String rangeLabel;

  /// "Updated 14:05" (already translated).
  final String updatedText;

  /// The brand line at the bottom of the page.
  final String footerText;

  final String? headlineLabel;
  final String? headlineValue;
  final String? headlineUnit;

  /// "+14% vs last week"; [deltaUp] true green, false red, null neutral.
  final String? deltaText;
  final bool? deltaUp;
  final String? subLine;

  final ShareChart? chart;
  final List<String> insights;
  final ShareStacked? stacked;
  final List<ShareSection> sections;
  final bool isRtl;

  /// Letters, digits and `-_` only: becomes the file name.
  final String fileSlug;
}

/// Bars (one axis) with optional "last period" marks.
class ShareChart {
  const ShareChart({
    required this.values,
    this.marks,
    this.highlight,
    this.axisLabels = const {},
    this.maxLabel = '',
    this.minLabel = '',
    this.legend = const [],
    this.barColors,
    this.legendColors,
  });

  final List<double> values;
  final List<double>? marks;
  final int? highlight;

  /// Bar index to its label under the axis.
  final Map<int, String> axisLabels;
  final String maxLabel;
  final String minLabel;
  final List<String> legend;

  /// One colour per bar, and one per [legend] entry, when the bars are not
  /// all the brand colour.
  final List<Color>? barColors;
  final List<Color>? legendColors;
}

class ShareStacked {
  const ShareStacked({required this.title, required this.segments});

  final String title;
  final List<ShareSegment> segments;
}

class ShareSegment {
  const ShareSegment({
    required this.label,
    required this.valueText,
    required this.fraction,
  });

  final String label;
  final String valueText;
  final double fraction;
}

/// A titled list of rows (best sellers, categories, shift figures...).
class ShareSection {
  const ShareSection({required this.title, required this.rows});

  final String title;
  final List<ShareRow> rows;
}

class ShareRow {
  const ShareRow({required this.label, required this.value, this.fraction});

  final String label;
  final String value;

  /// 0..1 draws a thin bar under the row; null draws none.
  final double? fraction;
}
