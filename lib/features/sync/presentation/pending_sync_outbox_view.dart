import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/sync/outbox/outbox_entry.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:amana_pos/features/sales_history/presentation/widgets/sale_format.dart';
import 'package:amana_pos/features/sync/presentation/bloc/pending_sync_bloc.dart';
import 'package:amana_pos/features/sync/presentation/widgets/catalog_editor.dart';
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

  /// A "Send now" run is in progress: waiting cards show their place in line.
  final bool sending;

  /// Opens an entity's edit form ("Edit and retry"); tests inject one.
  final CatalogEditorOpener editor;

  const PendingSyncOutboxView({
    super.key,
    required this.rows,
    this.failedUploads = const [],
    this.busy = false,
    this.sending = false,
    this.editor = openCatalogEditor,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final own = rows.where((r) => !r.otherScope);
    final help = [
      for (final r in own)
        if (r.entry.status == OutboxStatus.rejected) r,
    ];
    final waiting = [
      for (final r in own)
        if (r.entry.status != OutboxStatus.rejected) r,
    ];
    final others = [
      for (final r in rows)
        if (r.otherScope) r,
    ];
    _OutboxRow row(PendingSyncRow r) =>
        _OutboxRow(row: r, editor: editor, busy: busy, sending: sending);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.md,
      children: [
        if (help.isNotEmpty)
          DsFormGroup(
            header: tr.syGroupHelp,
            footer: tr.syNothingRemovedFoot,
            children: [for (final r in help) row(r)],
          ),
        if (waiting.isNotEmpty)
          DsFormGroup(
            header: tr.syWaitingHeader,
            children: [for (final r in waiting) row(r)],
          ),
        if (failedUploads.isNotEmpty)
          DsFormGroup(
            header: tr.syGroupPhotos,
            children: [
              for (final u in failedUploads) _UploadRow(upload: u, busy: busy),
            ],
          ),
        if (others.isNotEmpty)
          DsFormGroup(
            header: tr.syGroupOtherAccount,
            children: [
              for (final r in others) row(r),
              for (final scope in {for (final r in others) r.entry.scope})
                _DiscardScopeRow(rows: others, scope: scope),
            ],
          ),
      ],
    );
  }
}

/// Removes everything another account left unsent, after a confirm.
class _DiscardScopeRow extends StatelessWidget {
  final List<PendingSyncRow> rows;
  final String scope;
  const _DiscardScopeRow({required this.rows, required this.scope});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    return DsFormRow(
      onTap: () async {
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
          confirmLabel: tr.delete,
          cancelLabel: tr.cancel,
          isDestructive: true,
        );
        if (ok) bloc.add(OnPendingSyncDiscardScope(scope));
      },
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: ds.space.xs),
        child: DsText.headline(
          tr.syOxDiscardOtherAction,
          align: TextAlign.center,
          color: ds.color.systemNegativeForegroundPrimary,
        ),
      ),
    );
  }
}

/// One item: picture, what it is, what is wrong with it, and what to do. The
/// buttons stay visible: nothing hides behind a swipe.
class _ItemRow extends StatelessWidget {
  final IconData icon;
  final DsIconTileTone tone;
  final String title;
  final List<(String, Color)> notes;
  final List<Widget> actions;

  /// On the wire right now: a spinner replaces the picture.
  final bool sending;
  const _ItemRow({
    this.sending = false,
    required this.icon,
    required this.tone,
    required this.title,
    required this.notes,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.all(ds.space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ds.space.sm,
        children: [
          sending
              ? SizedBox.square(
                  dimension: ds.space(40),
                  child: Center(
                    child: SizedBox.square(
                      dimension: ds.space(22),
                      child: DsSpinner(color: ds.brand.brandBackgroundPrimary),
                    ),
                  ),
                )
              : DsIconTile(icon, tone: tone),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ds.space.xs2,
              children: [
                DsText.headline(title),
                for (final (text, color) in notes)
                  DsText.footnote(text, color: color),
                if (actions.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: ds.space.xs),
                    child: Wrap(
                      spacing: ds.space.xs,
                      runSpacing: ds.space.xs,
                      children: actions,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OutboxRow extends StatelessWidget {
  final PendingSyncRow row;
  final CatalogEditorOpener editor;
  final bool busy;
  final bool sending;
  const _OutboxRow({
    required this.row,
    required this.editor,
    this.busy = false,
    this.sending = false,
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

  /// What is happening to a row that was not refused.
  String? _state(BuildContext c) {
    switch (row.entry.status) {
      case OutboxStatus.rejected:
        return null;
      case OutboxStatus.blocked:
        return row.waitsBehind == null ? c.tr.syOxStateBlocked : null;
      case OutboxStatus.inflight:
        return c.tr.syOxStateInflight;
      case OutboxStatus.pending when sending && !row.otherScope:
        return c.tr.syOxStateQueued;
      default:
        return getIt.isRegistered<BusinessClock>()
            ? saleWhen(c, row.entry.occurredAt)
            : null;
    }
  }

  (IconData, DsIconTileTone) get _picture => switch (row.entry.entity) {
    'sale' => (PhosphorIconsFill.receipt, DsIconTileTone.brand),
    'stock' || 'inbound' => (PhosphorIconsFill.package, DsIconTileTone.brown),
    'product' => (PhosphorIconsFill.tag, DsIconTileTone.violet),
    'category' => (PhosphorIconsFill.squaresFour, DsIconTileTone.indigo),
    'vendor' => (PhosphorIconsFill.storefront, DsIconTileTone.orange),
    _ => (PhosphorIconsFill.cloud, DsIconTileTone.gray),
  };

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

    final state = _state(context);
    final (icon, tone) = _picture;
    return _ItemRow(
      icon: icon,
      tone: tone,
      sending: e.status == OutboxStatus.inflight,
      title: '${_entity(context)} · ${_title(context, row)}',
      notes: [
        if (state != null) (state, tertiary),
        if (row.otherScope) (tr.syOxOtherAccount, warning),
        // Still retrying, but the server has refused it at least once. The
        // number is for support; the words are ours, in the app's language.
        if (!rejected && (e.errorCode?.startsWith('http_') ?? false))
          (tr.syOxServerRefused(e.errorCode!.substring(5)), warning),
        // The server's localised sentence only: the code is for support, not
        // for the person reading the screen.
        if (rejected) (error, negative),
        if (row.missingDependency) (tr.syOxRetryMissingHint, warning),
        if (row.stale) (tr.syOxStaleHint, tertiary),
        if (!row.otherScope && !row.canDiscard)
          (tr.syOxDiscardBlockedByDependents(row.dependents), tertiary),
        if (row.waitsBehind != null)
          (tr.syOxWaitsBehind(_title(context, row.waitsBehind!)), tertiary),
      ],
      actions: [
        if (e.status != OutboxStatus.inflight) ...[
          if (row.canMerge)
            DsButton.neutral(
              key: ValueKey('pending-sync-merge-${e.mutationId}'),
              label: tr.syOxMerge,
              size: DsButtonSize.md,
              isLoading: busy,
              onPressed: merge,
            ),
          if (row.canEditRetry)
            DsButton.neutral(
              key: ValueKey('pending-sync-edit-${e.mutationId}'),
              label: tr.syOxEditRetry,
              size: DsButtonSize.md,
              isLoading: busy,
              onPressed: editRetry,
            )
          else if (rejected && !row.otherScope)
            DsButton.neutral(
              label: tr.syOxRetry,
              size: DsButtonSize.md,
              isLoading: busy,
              onPressed: retry,
            ),
          // Another account's rows are removed together, below (single-row
          // discard is refused). A create others wait on: merge or edit (I3).
          if (row.canDiscard)
            DsButton.neutral(
              label: tr.syOxDiscard,
              size: DsButtonSize.md,
              isDestructive: true,
              isLoading: busy,
              onPressed: discard,
            ),
        ],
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
    return _ItemRow(
      icon: PhosphorIconsFill.image,
      tone: DsIconTileTone.gray,
      title: '$entity · $name',
      notes: [
        (tr.syOxUploadFailed, ds.color.systemNegativeForegroundPrimary),
        if (error.isNotEmpty) (error, ds.color.systemNegativeForegroundPrimary),
      ],
      actions: [
        DsButton.neutral(
          key: ValueKey(
            'pending-sync-upload-retry-${upload.entity}-${upload.entityId}',
          ),
          label: tr.syOxRetry,
          size: DsButtonSize.md,
          isLoading: busy,
          onPressed: () => context.read<PendingSyncBloc>().add(
            OnPendingSyncRetryUpload(upload.entity, upload.entityId),
          ),
        ),
      ],
    );
  }
}
