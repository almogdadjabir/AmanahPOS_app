import 'package:amana_pos/features/reports_share/report_share_doc.dart';
import 'package:amana_pos/features/shifts/domain/shift.dart';
import 'package:amana_pos/features/shifts/presentation/shift_format.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;

/// One shift's summary (the Z-report rows of the detail sheet) as the shared
/// page. [drawer] false is the no-drawer layout: cash sales, other takings
/// and the total.
ReportShareDoc buildShiftShareDoc({
  required AppLocalizations tr,
  required String locale,
  required bool isRtl,
  required String businessName,
  required ShiftInfo shift,
  required ShiftFigures figures,
  required bool drawer,
  required Duration offset,
  required DateTime now,
}) {
  final f = figures;
  ShareRow row(String t, BigInt v) => ShareRow(label: t, value: shiftMoney(v));
  final rows = drawer
      ? [
          row(tr.sfOpening, f.parts.opening),
          row(tr.sfCashSales, f.parts.cashSales),
          row(tr.sfPayIns, f.parts.payIns),
          row(tr.sfRefunds, f.parts.refunds),
          row(tr.sfPayOuts, f.parts.payOuts),
          row(tr.sfLExpected, shift.expected ?? f.expected),
          if (shift.counted != null) row(tr.sfLCounted, shift.counted!),
        ]
      : [
          row(tr.sfCashSales, f.parts.cashSales),
          for (final o in f.other) row(o.method, o.amount),
          row(tr.sfTotal, f.salesTotal ?? BigInt.zero),
        ];
  final headline = drawer
      ? (shift.counted ?? shift.expected ?? f.expected)
      : (f.salesTotal ?? BigInt.zero);
  return ReportShareDoc(
    businessName: businessName,
    title: tr.sfTitle,
    rangeLabel: shiftSpan(shift.openedAt, shift.closedAt, offset),
    updatedText: tr.rpUpdated(DateFormat('HH:mm', 'en_US').format(now)),
    isRtl: isRtl,
    fileSlug: 'shift_summary',
    headlineLabel: drawer
        ? (shift.counted != null ? tr.sfLCounted : tr.sfLExpected)
        : tr.sfTotal,
    headlineValue: shiftMoney(headline),
    headlineUnit: tr.shUnit,
    subLine: shift.openedByName,
    sections: [ShareSection(title: tr.sfTitle, rows: rows)],
  );
}
