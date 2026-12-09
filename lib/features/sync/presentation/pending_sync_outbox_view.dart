import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/outbox/outbox_entry.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/features/sync/presentation/bloc/pending_sync_bloc.dart';
import 'package:amana_pos/features/sync/presentation/widgets/catalog_editor.dart';
import 'package:amana_pos/features/sync/presentation/widgets/sync_badge.dart';
import 'package:amana_pos/features/sync/presentation/widgets/sync_confirm_sheet.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sync-engine-on body of the Pending Sync screen: every unsynced outbox row
/// (current scope and other scopes) with retry / discard, the conflict
/// actions of rejected catalog rows (edit and retry, merge into existing),
/// and the parked image uploads with retry.
class PendingSyncOutboxView extends StatelessWidget {
  final List<PendingSyncRow> rows;
  final List<PendingUploadRow> failedUploads;

  /// An action is running: buttons show a spinner and ignore taps.
  final bool busy;

  /// Opens an entity's edit form ("Edit and retry"); tests inject one.
  final CatalogEditorOpener editor;

  const PendingSyncOutboxView({
    super.key,
    required this.rows,
    this.failedUploads = const [],
    this.busy = false,
    this.editor = openCatalogEditor,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final otherScopes = {
      for (final r in rows)
        if (r.otherScope) r.entry.scope,
    };
    final canSyncAll = rows.any(
      (r) =>
          !r.otherScope &&
          (r.entry.status == OutboxStatus.rejected ||
              r.entry.status == OutboxStatus.pending),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.sm,
      children: [
        const SyncBadge(),
        if (canSyncAll)
          DsButton.primary(
            key: const ValueKey('pending-sync-retry-all'),
            label: tr.syOxSyncAll,
            icon: PhosphorIconsRegular.arrowsClockwise,
            isLoading: busy,
            onPressed: () => context.read<PendingSyncBloc>().add(
              const OnPendingSyncRetryAll(),
            ),
          ),
        for (final r in rows) _OutboxRow(row: r, editor: editor, busy: busy),
        for (final u in failedUploads) _UploadRow(upload: u, busy: busy),
        for (final scope in otherScopes)
          DsButton.ghost(
            label: tr.syOxDiscardOtherAction,
            onPressed: () async {
              final bloc = context.read<PendingSyncBloc>();
              // Rows sent at least once may already be on the server.
              final maybeSent = rows.any(
                (r) => r.entry.scope == scope && r.entry.attempts > 0,
              );
              final ok = await showDsConfirmSheet(
                context,
                title: tr.syOxDiscardOtherTitle,
                message: maybeSent
                    ? '${tr.syOxDiscardOtherBody} '
                          '${tr.syOxDiscardOtherMaybeOnServer}'
                    : tr.syOxDiscardOtherBody,
                confirmLabel: tr.syOxDiscard,
                cancelLabel: tr.cancel,
                isDestructive: true,
              );
              if (ok) bloc.add(OnPendingSyncDiscardScope(scope));
            },
          ),
      ],
    );
  }
}

/// The rounded card every outbox / upload row sits in.
class _RowCard extends StatelessWidget {
  final List<Widget> children;
  const _RowCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Container(
      padding: EdgeInsets.all(ds.space.md),
      decoration: BoxDecoration(
        color: ds.color.globalBackgroundElevated,
        borderRadius: BorderRadius.circular(ds.radius.xl2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space.xs,
        children: children,
      ),
    );
  }
}

/// Title on the start side, state on the end side.
class _RowHeader extends StatelessWidget {
  final String title;
  final String state;
  final Color stateColor;
  const _RowHeader({
    required this.title,
    required this.state,
    required this.stateColor,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Row(
      spacing: ds.space.xs,
      children: [
        Expanded(child: DsText.headline(title)),
        DsText.footnote(state, color: stateColor),
      ],
    );
  }
}

class _OutboxRow extends StatelessWidget {
  final PendingSyncRow row;
  final CatalogEditorOpener editor;
  final bool busy;
  const _OutboxRow({
    required this.row,
    required this.editor,
    this.busy = false,
  });

  String _entity(BuildContext c) {
    final tr = c.tr;
    switch (row.entry.entity) {
      case 'sale':
        return tr.syOxEntitySale;
      case 'stock':
        return tr.syOxEntityStock;
      case 'inbound':
        return tr.syOxEntityInbound;
      case 'product':
        return tr.syOxEntityProduct;
      case 'category':
        return tr.syOxEntityCategory;
      case 'vendor':
        return tr.syOxEntityVendor;
      default:
        return tr.syOxEntityOther;
    }
  }

  String _state(BuildContext c) {
    final tr = c.tr;
    switch (row.entry.status) {
      case OutboxStatus.rejected:
        return tr.syOxStateRejected;
      case OutboxStatus.blocked:
        return tr.syOxStateBlocked;
      case OutboxStatus.inflight:
        return tr.syOxStateInflight;
      default:
        return tr.syOxStatePending;
    }
  }

  String _title(BuildContext c, PendingSyncRow r) {
    final name = r.label.isNotEmpty ? r.label : r.entry.entityId;
    final total = r.total == null ? '' : ' · ${_money(c, r.total!)}';
    return '$name$total';
  }

  /// Same money format as the sales screens ("26,400 SDG"); an
  /// unparseable amount is shown as stored.
  static String _money(BuildContext c, String raw) {
    final v = num.tryParse(raw);
    return v == null ? raw : saleMoney(c, v);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final negative = ds.color.systemNegativeForegroundPrimary;
    final warning = ds.color.systemWarningForegroundPrimary;
    final tertiary = ds.color.globalForegroundTertiary;
    final tr = context.tr;
    final e = row.entry;
    final rejected = e.status == OutboxStatus.rejected;
    final bloc = context.read<PendingSyncBloc>();
    final error = (e.errorMessage?.trim().isNotEmpty ?? false)
        ? e.errorMessage!.trim()
        : tr.syOxErrorFallback;

    Future<void> discard() async {
      final isSale = e.entity == 'sale';
      // Sent at least once (answer lost): the server may already have it.
      // Discard stays possible (no stuck rows), but "Send now" is offered:
      // a replay answers `duplicate` and the row becomes done.
      final maybeSent = e.attempts > 0;
      final body = isSale
          ? tr.syOxDiscardSaleBody
          : !row.isCatalog
          ? tr.syOxDiscardRowBody
          : e.op == 'create'
          ? tr.syOxDiscardCatalogCreateBody
          : tr.syOxDiscardCatalogEditBody;
      final choice = await showSyncConfirmChoice(
        context,
        title: isSale ? tr.syOxDiscardSaleTitle : tr.syOxDiscardRowTitle,
        message: maybeSent ? '$body ${tr.syOxDiscardMaybeOnServer}' : body,
        confirmLabel: tr.syOxDiscard,
        cancelLabel: tr.cancel,
        alternativeLabel: maybeSent ? tr.syOxSendNow : null,
      );
      switch (choice) {
        case SyncConfirmChoice.confirm:
          bloc.add(OnPendingSyncDiscardRow(e.mutationId));
        case SyncConfirmChoice.alternative:
          bloc.add(const OnPendingSyncSendNow());
        case SyncConfirmChoice.cancel:
          break;
      }
    }

    /// "Edit and retry": the normal edit form, then the edit is folded
    /// into the rejected row (only when something was saved).
    Future<void> editRetry() async {
      final target = await bloc.editTarget(row);
      if (target == null || !context.mounted) return;
      final json = target.json;
      if (json == null) {
        GlobalSnackBar.show(message: tr.syOxEditGone, isError: true);
        return;
      }
      await editor(context, e.entity, json);
      bloc.add(
        OnPendingSyncEditRetry(e.mutationId, editedAfterSeq: target.seq),
      );
    }

    /// Plain retry. A row naming an item that is gone from this phone is
    /// sent only after the user confirms (T5 I4): the server would record
    /// it without that link.
    Future<void> retry() async {
      if (row.missingDependency) {
        final ok = await showDsConfirmSheet(
          context,
          title: tr.syOxRetryMissingTitle,
          message: tr.syOxRetryMissingBody,
          confirmLabel: tr.syOxRetryMissingConfirm,
          cancelLabel: tr.cancel,
        );
        if (!ok) return;
      }
      bloc.add(OnPendingSyncRetryRow(e.mutationId));
    }

    /// "Merge into existing": a standard confirm with the affected counts
    /// and what happens to the copy (stock added, edits and photo dropped,
    /// M3) and to an inactive target (M2).
    Future<void> merge() async {
      final report = await bloc.previewMerge(row);
      if (!context.mounted) return;
      if (report == null) {
        // Refused (the row changed): the bloc reports it.
        bloc.add(OnPendingSyncMerge(e.mutationId));
        return;
      }
      final ok = await showDsConfirmSheet(
        context,
        title: tr.syOxMergeTitle,
        message: [
          tr.syOxMergeBody(row.conflictLabel ?? tr.syOxMergeExistingFallback),
          tr.syOxMergeCount(report.total),
          if (e.entity == 'product') tr.syOxMergeStockAdded,
          tr.syOxMergeEditsDropped,
          if (report.targetInactive) tr.syOxMergeTargetInactive,
        ].join(' '),
        confirmLabel: tr.syOxMerge,
        cancelLabel: tr.cancel,
      );
      if (ok) bloc.add(OnPendingSyncMerge(e.mutationId));
    }

    return _RowCard(
      children: [
        _RowHeader(
          title: '${_entity(context)} · ${_title(context, row)}',
          state: _state(context),
          stateColor: rejected ? negative : tertiary,
        ),
        if (row.otherScope)
          DsText.footnote(tr.syOxOtherAccount, color: warning),
        // Still retrying, but the server has refused it at least once. The
        // number is for support; the words are ours, in the app's language.
        if (!rejected && (e.errorCode?.startsWith('http_') ?? false))
          DsText.footnote(
            tr.syOxServerRefused(e.errorCode!.substring(5)),
            color: warning,
          ),
        if (rejected)
          // The server's localised sentence only: the code is for support,
          // not for the person reading the screen.
          DsText.footnote(error, color: negative),
        if (row.missingDependency)
          DsText.footnote(tr.syOxRetryMissingHint, color: warning),
        if (row.stale) DsText.footnote(tr.syOxStaleHint, color: tertiary),
        if (!row.otherScope && !row.canDiscard)
          DsText.footnote(
            tr.syOxDiscardBlockedByDependents(row.dependents),
            color: tertiary,
          ),
        if (row.waitsBehind != null)
          DsText.footnote(
            tr.syOxWaitsBehind(_title(context, row.waitsBehind!)),
            color: tertiary,
          ),
        if (e.status != OutboxStatus.inflight)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Wrap(
              spacing: ds.space.xs,
              children: [
                if (row.canEditRetry)
                  DsButton.ghost(
                    key: ValueKey('pending-sync-edit-${e.mutationId}'),
                    label: tr.syOxEditRetry,
                    isLoading: busy,
                    onPressed: editRetry,
                  )
                else if (rejected && !row.otherScope)
                  DsButton.ghost(
                    label: tr.syOxRetry,
                    isLoading: busy,
                    onPressed: retry,
                  ),
                if (row.canMerge)
                  DsButton.ghost(
                    key: ValueKey('pending-sync-merge-${e.mutationId}'),
                    label: tr.syOxMerge,
                    isLoading: busy,
                    onPressed: merge,
                  ),
                // Another account's rows: "Discard other account's changes"
                // below (single-row discard is refused). A create others
                // wait on: merge or edit instead (I3).
                if (row.canDiscard)
                  DsButton.ghost(
                    label: tr.syOxDiscard,
                    isLoading: busy,
                    onPressed: discard,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A parked image upload (403 / 404 / 413 / unreadable file) with retry.
class _UploadRow extends StatelessWidget {
  final PendingUploadRow upload;
  final bool busy;
  const _UploadRow({required this.upload, this.busy = false});

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    final entity = upload.entity == 'category'
        ? tr.syOxEntityCategory
        : tr.syOxEntityProduct;
    final name = upload.label.isNotEmpty ? upload.label : upload.entityId;
    final error = upload.error?.trim() ?? '';
    return _RowCard(
      children: [
        _RowHeader(
          title: '$entity · $name',
          state: tr.syOxUploadFailed,
          stateColor: ds.color.systemNegativeForegroundPrimary,
        ),
        if (error.isNotEmpty)
          DsText.footnote(
            error,
            color: ds.color.systemNegativeForegroundPrimary,
          ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: DsButton.ghost(
            key: ValueKey(
              'pending-sync-upload-retry-${upload.entity}-${upload.entityId}',
            ),
            label: tr.syOxRetry,
            isLoading: busy,
            onPressed: () => context.read<PendingSyncBloc>().add(
              OnPendingSyncRetryUpload(upload.entity, upload.entityId),
            ),
          ),
        ),
      ],
    );
  }
}
