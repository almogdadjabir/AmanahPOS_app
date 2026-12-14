import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/sync/presentation/bloc/pending_sync_bloc.dart';
import 'package:amana_pos/features/sync/presentation/pending_sync_outbox_view.dart';
import 'package:amana_pos/features/sync/presentation/widgets/data_drift_banner.dart';
import 'package:amana_pos/features/sync/presentation/widgets/sync_hero.dart';
import 'package:amana_pos/utilities/global_snackbar.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PendingSyncScreen extends StatefulWidget {
  const PendingSyncScreen({super.key});

  @override
  State<PendingSyncScreen> createState() => _PendingSyncScreenState();
}

class _PendingSyncScreenState extends State<PendingSyncScreen> {
  @override
  void initState() {
    super.initState();
    context.read<PendingSyncBloc>().add(const OnPendingSyncLoad());
  }

  Future<void> _refresh() async {
    final bloc = context.read<PendingSyncBloc>();
    bloc.add(const OnPendingSyncLoad());
    try {
      await bloc.stream
          .firstWhere(
            (s) =>
                s.status == PendingSyncStatus.loaded ||
                s.status == PendingSyncStatus.error,
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Timed out: let the control settle.
    }
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom + ds.space.xl;

    return DsPage.pushed(
      title: context.tr.syTitle,
      child: BlocConsumer<PendingSyncBloc, PendingSyncState>(
        // A refused or failed discard / retry is never silent.
        listenWhen: (p, c) => c.failure != null && c.failureSeq != p.failureSeq,
        listener: (context, state) => GlobalSnackBar.show(
          message: _failureText(state.failure!),
          isError: true,
        ),
        builder: (context, state) => CustomScrollView(
          clipBehavior: Clip.none,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: _refresh),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                DsPage.contentTop(context),
                ds.space.md,
                bottomInset,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [const DataDriftBanner(), _content(state)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _failureText(PendingSyncFailure f) {
    final tr = context.tr;
    return switch (f) {
      PendingSyncFailure.discardSending => tr.syOxDiscardSending,
      PendingSyncFailure.discardAlreadySynced => tr.syOxDiscardAlreadySynced,
      PendingSyncFailure.discardOtherScope => tr.syOxDiscardOtherScope,
      PendingSyncFailure.actionFailed => tr.syOxActionFailed,
      PendingSyncFailure.mergeRefused => tr.syOxMergeRefused,
      PendingSyncFailure.editNotSaved => tr.syOxEditNotSaved,
      PendingSyncFailure.discardHasDependents => tr.syOxDiscardHasDependents,
      PendingSyncFailure.discardMayBeOnServer =>
        tr.syOxDiscardMayBeOnServerFailure,
    };
  }

  Widget _content(PendingSyncState state) {
    final tr = context.tr;

    if (state.isLoading || state.status == PendingSyncStatus.initial) {
      return const _HeaderSkeleton();
    }

    if (state.status == PendingSyncStatus.error) {
      return DsErrorView(
        title: tr.somethingWentWrong,
        message: tr.nfErrorBody,
        icon: PhosphorIconsRegular.wifiSlash,
        retryLabel: tr.retry,
        onRetry: () =>
            context.read<PendingSyncBloc>().add(const OnPendingSyncLoad()),
      );
    }

    final ds = context.ds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.md,
      children: [
        SyncHero(
          rows: state.rows,
          failedUploads: state.failedUploads,
          busy: state.busy,
          sendTotal: state.sendTotal,
        ),
        PendingSyncOutboxView(
          rows: state.rows,
          failedUploads: state.failedUploads,
          busy: state.busy,
          sending: state.isSending,
        ),
      ],
    );
  }
}

class _HeaderSkeleton extends StatelessWidget {
  const _HeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsSkeletonScope(
      child: Container(
        padding: EdgeInsets.all(ds.space.md),
        decoration: ShapeDecoration(
          color: ds.color.globalBackgroundElevated,
          shape: DsShape.adaptive(
            borderRadius: BorderRadius.circular(ds.radius.xl3),
          ),
        ),
        child: Column(
          spacing: ds.space.sm,
          children: [
            DsSkeleton(height: ds.space(50), width: ds.space(80)),
            DsSkeleton.line(width: ds.space(150)),
            DsSkeleton(height: ds.space(48)),
          ],
        ),
      ),
    );
  }
}
