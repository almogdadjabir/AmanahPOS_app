import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/outbox/outbox_entry.dart';
import 'package:amana_pos/core/sync/sync_engine.dart';
import 'package:amana_pos/core/sync/sync_flags.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/features/sync/presentation/bloc/pending_sync_bloc.dart';
import 'package:amana_pos/features/sync/presentation/bloc/sync_badge_cubit.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The one answer at the top of the screen: is everything sent? Counts come
/// from the rows on screen; the engine only adds why (offline, signed out)
/// and when something was last sent.
class SyncHero extends StatefulWidget {
  final List<PendingSyncRow> rows;
  final List<PendingUploadRow> failedUploads;
  final bool busy;

  /// Rows that were waiting when "Send now" started (0 = no run).
  final int sendTotal;

  const SyncHero({
    super.key,
    required this.rows,
    required this.failedUploads,
    required this.busy,
    this.sendTotal = 0,
  });

  @override
  State<SyncHero> createState() => _SyncHeroState();
}

class _SyncHeroState extends State<SyncHero> {
  // A design-frame value; DsIcon scales it.
  static const double _glyph = 30;

  // Resolved once: a future created in build() restarts on every rebuild.
  late final Future<SyncBadgeCubit>? _cubit = kSyncEngineEnabled
      ? getIt.getAsync<SyncBadgeCubit>()
      : null;

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return _card(context, null);
    return FutureBuilder<SyncBadgeCubit>(
      future: cubit,
      builder: (context, snap) {
        final bloc = snap.data;
        if (bloc == null) return _card(context, null);
        return BlocBuilder<SyncBadgeCubit, SyncBadgeState>(
          bloc: bloc,
          builder: (context, s) => _card(context, s.status),
        );
      },
    );
  }

  Widget _card(BuildContext context, SyncStatus? status) {
    final ds = context.ds;
    final c = ds.color;
    final tr = context.tr;
    final own = widget.rows.where((r) => !r.otherScope).toList();
    final help =
        own.where((r) => r.entry.status == OutboxStatus.rejected).length +
        widget.failedUploads.length;
    final waiting = own
        .where((r) => r.entry.status != OutboxStatus.rejected)
        .length;
    final sending =
        status?.phase == SyncPhase.pushing ||
        own.any((r) => r.entry.status == OutboxStatus.inflight);
    final canSend = own.any(
      (r) =>
          r.entry.status == OutboxStatus.rejected ||
          r.entry.status == OutboxStatus.pending,
    );
    final otherAccount = widget.rows.any((r) => r.otherScope);

    // A "Send now" run: X of N, counted from what is still waiting.
    final running = widget.sendTotal > 0;
    final done = running
        ? (widget.sendTotal - waiting).clamp(0, widget.sendTotal)
        : 0;

    final (
      Color color,
      IconData? icon,
      String title,
      String body,
    ) = (status?.needsLogin ?? false)
        ? (
            c.systemNegativeBackgroundPrimary,
            PhosphorIconsBold.key,
            tr.syOxNeedsLogin,
            tr.syHeroSignInBody,
          )
        : running && waiting > 0
        ? (
            ds.brand.brandBackgroundPrimary,
            null,
            tr.syHeroProgress(done, widget.sendTotal),
            tr.syHeroSendingBody,
          )
        : sending && waiting > 0
        ? (
            ds.brand.brandBackgroundPrimary,
            null,
            tr.sySyncing,
            tr.syHeroSendingBody,
          )
        : help > 0
        ? (
            c.systemNegativeBackgroundPrimary,
            PhosphorIconsBold.exclamationMark,
            tr.syHeroHelp(help),
            tr.syHeroHelpBody,
          )
        : waiting > 0
        ? (
            c.systemWarningBackgroundPrimary,
            PhosphorIconsBold.arrowUp,
            tr.syHeroWaiting(waiting),
            status != null && !status.serverReachable
                ? tr.syHeroOffline
                : tr.syHeroSafe,
          )
        : (
            c.systemPositiveBackgroundPrimary,
            PhosphorIconsBold.check,
            tr.syAllDoneTitle,
            otherAccount ? tr.syHeroOtherAccount : _lastSent(context, status),
          );

    return Container(
      padding: EdgeInsets.all(ds.space.md),
      decoration: ShapeDecoration(
        color: c.globalBackgroundElevated,
        shape: DsShape.adaptive(
          borderRadius: BorderRadius.circular(ds.radius.xl3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ExcludeSemantics(
              child: Container(
                width: ds.space(64),
                height: ds.space(64),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: icon == null
                    ? SizedBox.square(
                        dimension: ds.space(28),
                        child: DsSpinner(color: c.globalForegroundOnAccent),
                      )
                    : DsIcon(
                        icon,
                        size: _glyph,
                        color: c.globalForegroundOnAccent,
                      ),
              ),
            ),
          ),
          SizedBox(height: ds.space.sm),
          DsText.title2(title, align: TextAlign.center),
          SizedBox(height: ds.space.xs2),
          DsText.footnote(
            body,
            align: TextAlign.center,
            color: c.globalForegroundSecondary,
          ),
          if (running && waiting > 0) ...[
            SizedBox(height: ds.space.md),
            _ProgressBar(value: done / widget.sendTotal),
          ] else if (canSend) ...[
            SizedBox(height: ds.space.md),
            DsButton.primary(
              key: const ValueKey('pending-sync-retry-all'),
              label: tr.syOxSyncAll,
              isLoading: widget.busy || running,
              onPressed: () => context.read<PendingSyncBloc>().add(
                const OnPendingSyncRetryAll(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _lastSent(BuildContext context, SyncStatus? status) {
    final at = status?.lastSyncedAt;
    return at != null && getIt.isRegistered<BusinessClock>()
        ? context.tr.syLastSynced(saleWhen(context, at))
        : context.tr.syAllDoneBody;
  }
}

/// Thin determinate bar under the "Sent X of N" title.
class _ProgressBar extends StatelessWidget {
  final double value;
  const _ProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final h = ds.space(6);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(h),
        child: Stack(
          children: [
            Container(height: h, color: ds.color.globalBackgroundMuted),
            AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              widthFactor: value.clamp(0.04, 1.0),
              child: Container(
                height: h,
                color: ds.brand.brandBackgroundPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
