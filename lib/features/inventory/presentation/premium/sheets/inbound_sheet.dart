import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/features/inventory/data/models/responses/inbound_response_dto.dart';
import 'package:amana_pos/features/inventory/presentation/bloc/inbound_bloc.dart';
import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Opens the receipt history (stock received from vendors) as a page.
void showInboundHistorySheet(BuildContext context) {
  final inboundBloc = context.read<InboundBloc>()
    ..add(const OnInboundStarted());

  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: inboundBloc,
        child: const _InboundHistoryPage(),
      ),
    ),
  );
}

class _InboundHistoryPage extends StatelessWidget {
  const _InboundHistoryPage();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return DsPage.pushed(
      title: tr.ibxReceiptHistory,
      subtitle: tr.ibxReceiptHistorySub,
      trailing: DsButton.secondary(
        icon: PhosphorIconsRegular.arrowsClockwise,
        semanticLabel: tr.retry,
        size: DsButtonSize.md,
        onPressed: () =>
            context.read<InboundBloc>().add(const OnInboundStarted()),
      ),
      child: const _HistoryList(),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList();

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final tr = context.tr;
    return BlocBuilder<InboundBloc, InboundState>(
      // The list reads only these; a save (submitStatus) must not rebuild it.
      buildWhen: (p, c) =>
          p.status != c.status ||
          p.history != c.history ||
          p.currentPage != c.currentPage ||
          p.totalPages != c.totalPages,
      builder: (context, state) {
        if (state.status == InboundStatus.loading && state.history.isEmpty) {
          return const Center(child: DsSpinner());
        }
        if (state.status == InboundStatus.failure && state.history.isEmpty) {
          return Center(
            child: DsErrorView(
              key: const ValueKey('inbound-history-error'),
              title: tr.pcErrorTitle,
              message: tr.pcErrorBody,
              retryLabel: tr.retry,
              icon: PhosphorIconsRegular.wifiSlash,
              onRetry: () =>
                  context.read<InboundBloc>().add(const OnInboundStarted()),
            ),
          );
        }
        if (state.history.isEmpty) {
          return Center(
            child: DsEmptyView(
              icon: PhosphorIconsRegular.package,
              title: tr.ibxNoHistory,
            ),
          );
        }
        final loadingMore = state.status == InboundStatus.loadingMore;
        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is ScrollEndNotification &&
                n.metrics.extentAfter < ds.space(200) &&
                state.hasMorePages) {
              context.read<InboundBloc>().add(const OnInboundLoadMore());
            }
            return false;
          },
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              ds.space.md,
              MediaQuery.paddingOf(context).top + ds.space.sm,
              ds.space.md,
              MediaQuery.paddingOf(context).bottom + ds.space.md,
            ),
            children: [
              DsList(
                hasBackground: true,
                hasDivider: true,
                children: [
                  for (final tx in state.history) _HistoryTile(tx: tx),
                ],
              ),
              if (loadingMore)
                Padding(
                  padding: EdgeInsets.all(ds.space.md),
                  child: const Center(child: DsSpinner()),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final InboundTransactionData tx;
  const _HistoryTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final date = tx.createdAt != null ? tx.createdAt!.substring(0, 10) : '';
    final subtitle = [
      if (tx.vendorName != null) tx.vendorName!,
      if (date.isNotEmpty) date,
    ].join(' · ');
    return DsListItem(
      trailing: DsListTrailing(
        variant: DsListTrailingVariant.text2Line,
        type: Text2LineType.balance,
        text: tr.ibxItems(tx.itemCount),
        amount: tx.totalQuantity == null
            ? ''
            : tr.ibxQty('${tx.totalQuantity}'),
      ),
      child: DsListText.twoLine(
        tx.reference ?? '—',
        twoLineType: DsListTextTwoLineType.labelText,
        subtitle: subtitle.isEmpty ? null : subtitle,
      ),
    );
  }
}
