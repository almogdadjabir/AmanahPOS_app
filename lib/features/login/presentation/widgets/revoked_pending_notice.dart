import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/sync_state_store.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';

/// Shown on the login screen after a revoke / disable that left unsynced
/// rows on the device (see RevokeSessionPolicy). Renders nothing otherwise.
class RevokedPendingNotice extends StatefulWidget {
  const RevokedPendingNotice({super.key, this.loader});

  /// Test seam; defaults to the app's [SyncStateStore].
  final Future<RevokeMarker?> Function()? loader;

  @override
  State<RevokedPendingNotice> createState() => _RevokedPendingNoticeState();
}

class _RevokedPendingNoticeState extends State<RevokedPendingNotice> {
  RevokeMarker? _marker;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final load =
          widget.loader ?? () => getIt<SyncStateStore>().revokeMarker();
      final m = await load();
      if (mounted) setState(() => _marker = m);
    } catch (_) {
      // No notice rather than a broken login screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _marker;
    if (m == null) return const SizedBox.shrink();
    final ds = context.ds;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.all(ds.space.md),
        child: DsInlineAlert.negative(
          title: context.tr.loginRevokedPendingTitle,
          message: context.tr.loginRevokedPendingBody(m.pendingCount),
        ),
      ),
    );
  }
}
