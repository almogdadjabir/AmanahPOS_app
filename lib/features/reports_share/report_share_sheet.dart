import 'dart:convert';
import 'dart:typed_data';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/offline/offline_db.dart';
import 'package:amana_pos/features/receipt/services/receipt_export.dart';
import 'package:amana_pos/features/reports_share/report_share_doc.dart';
import 'package:amana_pos/features/reports_share/report_share_page.dart';
import 'package:amana_pos/core/responsive/adaptive_sheet.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';

/// Writes and shares one file (the real one is [shareExportFile]).
typedef ShareFileFn =
    Future<void> Function(Uint8List bytes, String name, String mime, Rect? o);

/// The business name for the report page, read from the local database (no
/// network). Empty when it cannot be read.
Future<String> loadShareBusinessName() async {
  try {
    final db = await getIt<OfflineDb>().database;
    final queries = <Future<List<Map<String, Object?>>> Function()>[
      () => db.query(
        'synced_entities',
        columns: ['json'],
        where: 'entity = ?',
        whereArgs: ['business'],
        limit: 1,
      ),
      () => db.query('businesses', columns: ['json'], limit: 1),
    ];
    for (final q in queries) {
      final rows = await q();
      if (rows.isEmpty) continue;
      final j = jsonDecode(rows.first['json'] as String);
      final name = j is Map ? (j['name'] as String? ?? '').trim() : '';
      if (name.isNotEmpty) return name;
    }
  } catch (_) {
    // No database yet (or no business row): the page just has no name line.
  }
  return '';
}

/// A safe file name: `slug_20261129_1405.png`.
String reportFileName(String slug, String ext, [DateTime? now]) {
  final t = now ?? DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  final clean = slug
      .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');
  final base = clean.isEmpty ? 'report' : clean;
  return '${base}_${t.year}${two(t.month)}${two(t.day)}_${two(t.hour)}${two(t.minute)}.$ext';
}

/// Loads the business name, builds the page with [build] and opens the share
/// sheet. The one call every report's Share button makes.
Future<void> shareReport(
  BuildContext context,
  ReportShareDoc Function(String businessName) build,
) async {
  final name = await loadShareBusinessName();
  if (!context.mounted) return;
  await showReportShareSheet(context, doc: build(name));
}

/// The same sheet as the receipt's: Share as image, Share as PDF. (Print is
/// left out: a report page is a phone-width picture, not a roll-width paper,
/// and the printer path only prints the receipt roll.)
Future<void> showReportShareSheet(
  BuildContext context, {
  required ReportShareDoc doc,
  ShareFileFn shareFile = shareExportFile,
}) {
  // Locked while a file is being written.
  final dismissible = ValueNotifier<bool>(true);
  return showAdaptivePanel<void>(
    context,
    dismissible: dismissible,
    builder: (ctx) => ReportShareView(
      doc: doc,
      shareFile: shareFile,
      dismissible: dismissible,
    ),
  );
}

class ReportShareView extends StatefulWidget {
  const ReportShareView({
    super.key,
    required this.doc,
    this.shareFile = shareExportFile,
    this.dismissible,
  });

  final ValueNotifier<bool>? dismissible;
  final ReportShareDoc doc;
  final ShareFileFn shareFile;

  @override
  State<ReportShareView> createState() => _ReportShareViewState();
}

class _ReportShareViewState extends State<ReportShareView> {
  final ValueNotifier<bool> _busy = ValueNotifier<bool>(false);
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _busy.dispose();
    super.dispose();
  }

  Future<RenderedReceipt> _render() => renderReceiptWidgetPng(
    context,
    ReportSharePage(doc: widget.doc),
    width: ReportSharePage.width,
  );

  Rect? _origin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _run(Future<void> Function() job) async {
    if (_busy.value) return;
    _busy.value = true;
    widget.dismissible?.value = false;
    try {
      await job();
    } catch (e, st) {
      debugPrint('Report share failed: $e\n$st');
      if (mounted) GlobalSnackBar.showError(message: context.tr.rsFailed);
    } finally {
      if (!_disposed) {
        _busy.value = false;
        widget.dismissible?.value = true;
      }
    }
  }

  Future<void> _image() => _run(() async {
    final origin = _origin();
    final r = await _render();
    await widget.shareFile(
      r.png,
      reportFileName(widget.doc.fileSlug, 'png'),
      'image/png',
      origin,
    );
  });

  Future<void> _pdf() => _run(() async {
    final origin = _origin();
    final r = await _render();
    final pdf = await buildReceiptPdf(
      r.png,
      widthPx: r.width,
      heightPx: r.height,
      title: widget.doc.title,
    );
    await widget.shareFile(
      pdf,
      reportFileName(widget.doc.fileSlug, 'pdf'),
      'application/pdf',
      origin,
    );
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return ValueListenableBuilder<bool>(
      valueListenable: _busy,
      builder: (context, busy, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.sm,
        children: [
          DsText.headline(tr.rsTitle, align: TextAlign.center),
          DsList(
            hasDivider: true,
            spacing: DsSpace.zero,
            children: [
              DsListItem(
                onTap: busy ? null : _image,
                state: busy ? DsListItemState.disabled : DsListItemState.normal,
                leading: DsListLeading.glyph(PhosphorIconsRegular.export),
                child: DsListText.oneLine(tr.rcShareImage),
              ),
              DsListItem(
                onTap: busy ? null : _pdf,
                state: busy ? DsListItemState.disabled : DsListItemState.normal,
                leading: DsListLeading.glyph(PhosphorIconsRegular.export),
                child: DsListText.oneLine(tr.rcSharePdf),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
