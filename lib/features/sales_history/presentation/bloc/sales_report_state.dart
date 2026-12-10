import 'package:amana_pos/features/sales_history/data/models/sales_report_dto.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

enum SalesReportBlocStatus { initial, loading, loaded, failure }

enum ReportPreset { today, yesterday, thisWeek, thisMonth, custom }

class SalesReportState extends Equatable {
  final SalesReportBlocStatus status;
  final ReportPreset preset;
  final DateTimeRange? customRange;
  final SalesReport? report;

  /// The period right before [report]'s, for the change pill. Null when it
  /// could not be loaded: the pill is simply not shown.
  final SalesReport? previous;

  /// Today only: yesterday up to this time of day, for the change pill.
  /// [previous] stays whole for the chart.
  final SalesReport? previousSoFar;

  /// Whole periods back from the running one.
  final int offset;
  final DateTime? from;
  final DateTime? to;
  final String? errorMessage;

  /// When [report] was loaded (or last cached, when [offline]).
  final DateTime? updatedAt;

  /// [report] is the copy kept on the device, not a fresh one.
  final bool offline;

  const SalesReportState({
    this.status = SalesReportBlocStatus.initial,
    this.preset = ReportPreset.today,
    this.customRange,
    this.report,
    this.previous,
    this.previousSoFar,
    this.offset = 0,
    this.from,
    this.to,
    this.errorMessage,
    this.updatedAt,
    this.offline = false,
  });

  SalesReportState copyWith({
    SalesReportBlocStatus? status,
    ReportPreset? preset,
    DateTimeRange? customRange,
    SalesReport? report,
    SalesReport? previous,
    SalesReport? previousSoFar,
    int? offset,
    DateTime? from,
    DateTime? to,
    String? errorMessage,
    DateTime? updatedAt,
    bool? offline,
    bool clearReport = false,
    bool clearPrevious = false,
    bool clearError = false,
    bool clearCustomRange = false,
  }) => SalesReportState(
    status: status ?? this.status,
    preset: preset ?? this.preset,
    customRange: clearCustomRange ? null : (customRange ?? this.customRange),
    report: clearReport ? null : (report ?? this.report),
    previous: (clearReport || clearPrevious)
        ? null
        : (previous ?? this.previous),
    // Set together with [previous]; never carried over to another period.
    previousSoFar: (clearReport || clearPrevious || previous != null)
        ? previousSoFar
        : this.previousSoFar,
    offset: offset ?? this.offset,
    from: from ?? this.from,
    to: to ?? this.to,
    updatedAt: clearReport ? null : (updatedAt ?? this.updatedAt),
    offline: offline ?? this.offline,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
  );

  @override
  List<Object?> get props => [
    status,
    preset,
    customRange,
    report,
    previous,
    previousSoFar,
    offset,
    from,
    to,
    errorMessage,
    updatedAt,
    offline,
  ];
}
