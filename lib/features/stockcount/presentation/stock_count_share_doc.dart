import 'package:amana_pos/core/sync/decimal3.dart';
import 'package:amana_pos/features/reports_share/report_share_doc.dart';
import 'package:amana_pos/features/stockcount/presentation/bloc/stock_count_cubit.dart';
import 'package:amana_pos/l10n/app_localizations.dart';
import 'package:intl/intl.dart' show DateFormat;

/// The most product lines on the shared page; the rest is a "+N more" line
/// so the picture stays a size a chat app can show.
const int kCountShareMaxRows = 40;

/// The stock count's variance: every product whose count differs from the
/// system, with both quantities. Units only (no money anywhere).
ReportShareDoc buildStockCountShareDoc({
  required AppLocalizations tr,
  required String locale,
  required bool isRtl,
  required String businessName,
  required List<CountEntry> differing,
  required DateTime now,
}) {
  var added = BigInt.zero;
  var taken = BigInt.zero;
  for (final e in differing) {
    final d = e.diff!;
    if (d.isNegative) {
      taken += d.abs();
    } else {
      added += d;
    }
  }
  final sorted = [...differing]
    ..sort((a, b) => b.diff!.abs().compareTo(a.diff!.abs()));
  final shown = sorted.take(kCountShareMaxRows).toList();
  final maxDiff = sorted.isEmpty ? BigInt.one : sorted.first.diff!.abs();
  return ReportShareDoc(
    businessName: businessName,
    title: tr.scTitle,
    rangeLabel: DateFormat.yMMMEd(locale).format(now),
    updatedText: tr.rpUpdated(DateFormat('HH:mm', 'en_US').format(now)),
    isRtl: isRtl,
    fileSlug: 'stock_count',
    headlineLabel: tr.scProducts,
    headlineValue: '${differing.length}',
    subLine:
        '${tr.scAdded}: +${Decimal3.format(added)}  ·  ${tr.scTakenOff}: −${Decimal3.format(taken)}',
    sections: [
      ShareSection(
        title: tr.rsCountVariance,
        rows: [
          for (final e in shown)
            ShareRow(
              label:
                  '${e.row.product.name ?? ''}  (${Decimal3.format(e.system)} → ${Decimal3.format(e.counted!)})',
              value:
                  '${e.diff!.isNegative ? '−' : '+'}${Decimal3.format(e.diff!.abs())}',
              fraction: e.diff!.abs().toDouble() / maxDiff.toDouble(),
            ),
          if (sorted.length > shown.length)
            ShareRow(
              label: tr.rsMoreLines('${sorted.length - shown.length}'),
              value: '',
            ),
        ],
      ),
    ],
  );
}
