import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:amana_pos/core/sync/sync_triggers.dart';
import 'package:amana_pos/features/sales_history/presentation/bloc/sales_report_state.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Fetches the other phones' sales before the report is read again. Does
/// nothing when sync is not set up, and never fails the refresh.
Future<void> pullReportData() async {
  if (!getIt.isRegistered<SyncTriggers>()) return;
  try {
    final triggers = await getIt.getAsync<SyncTriggers>();
    await triggers.syncNow().timeout(const Duration(seconds: 8));
  } catch (_) {
    // Offline or slow: the report on this phone is still shown.
  }
}

/// How fresh the numbers are: the last sync and what still waits to upload,
/// or when the report was read if this phone does not sync.
class ReportFooter extends StatefulWidget {
  const ReportFooter({super.key, required this.state});

  final SalesReportState state;

  @override
  State<ReportFooter> createState() => _ReportFooterState();
}

class _ReportFooterState extends State<ReportFooter> {
  SyncStatus? _sync;
  StreamSubscription<SyncStatus>? _sub;

  @override
  void initState() {
    super.initState();
    unawaited(_listen());
  }

  Future<void> _listen() async {
    if (!getIt.isRegistered<SyncEngine>()) return;
    try {
      final engine = await getIt.getAsync<SyncEngine>();
      if (!mounted) return;
      setState(() => _sync = engine.current);
      _sub = engine.status.listen((s) {
        if (mounted) setState(() => _sync = s);
      });
    } catch (_) {
      // No engine: keep the "Updated" line.
    }
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  String _time(DateTime t) => DateFormat('HH:mm', 'en_US').format(t.toLocal());

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final state = widget.state;
    final synced = _sync?.lastSyncedAt;
    final waiting = _sync?.pending ?? 0;
    final stamp = _time(state.updatedAt ?? DateTime.now());
    final first = state.offline
        ? tr.rpUpdatedOffline(stamp)
        : (synced == null
              ? tr.rpUpdated(stamp)
              : tr.rpLastSynced(_time(synced)));
    final text = waiting > 0
        ? '$first · ${tr.rpWaitingUpload(waiting)}'
        : first;
    return Padding(
      padding: EdgeInsets.only(top: ds.space.md, bottom: ds.space.xs2),
      child: Center(
        child: DsText.footnote(
          text,
          align: TextAlign.center,
          color: state.offline
              ? ds.color.systemWarningForegroundPrimary
              : ds.color.globalForegroundTertiary,
        ),
      ),
    );
  }
}
