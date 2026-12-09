import 'dart:async';

import 'package:amana_design_system/amana_design_system.dart';
import 'package:amana_pos/common/localization/app_localizations_extension.dart';
import 'package:amana_pos/core/time/business_clock.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/presentation/bloc/notification_bloc.dart';
import 'package:amana_pos/features/notification/presentation/notification_detail_screen.dart';
import 'package:amana_pos/features/notification/presentation/widgets/notification_skeleton.dart';
import 'package:amana_pos/features/notification/presentation/widgets/notification_tile.dart';
import 'package:amana_pos/utilities/dependencies_provider.dart';
import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _scrollCtrl = ScrollController();

  bool _unreadOnly = false;
  bool _loadMoreLock = false;
  Timer? _loadMoreTimer;

  @override
  void initState() {
    super.initState();
    context.read<NotificationBloc>().add(
      const OnNotificationInitial(force: true),
    );
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _loadMoreTimer?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients || _loadMoreLock) return;

    final state = context.read<NotificationBloc>().state;
    if (!state.hasMore) return;
    if (state.status == NotificationStatus.loading) return;
    if (state.status == NotificationStatus.loadingMore) return;
    if (state.notifications.isEmpty) return;

    final position = _scrollCtrl.position;
    if (position.pixels < position.maxScrollExtent - context.ds.space(260)) {
      return;
    }

    _loadMoreLock = true;
    context.read<NotificationBloc>().add(const OnLoadMoreNotifications());

    _loadMoreTimer?.cancel();
    _loadMoreTimer = Timer(const Duration(milliseconds: 500), () {
      _loadMoreLock = false;
    });
  }

  Future<void> _refresh() async {
    final bloc = context.read<NotificationBloc>();
    bloc.add(const OnNotificationInitial(force: true));
    try {
      await bloc.stream
          .firstWhere(
            (s) =>
                !s.isRefreshing &&
                (s.status == NotificationStatus.success ||
                    s.status == NotificationStatus.failure),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Timed out: let the control settle, current data stays on screen.
    }
  }

  void _open(NotificationItem item) {
    if (!item.isRead) {
      context.read<NotificationBloc>().add(OnMarkNotificationRead(item.id));
    }
    NotificationDetailScreen.open(context, item);
  }

  void _read(NotificationItem item) {
    context.read<NotificationBloc>().add(OnMarkNotificationRead(item.id));
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final ds = context.ds;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom + ds.space.xl;

    return DsPage.pushed(
      title: tr.nfTitle,
      trailing: BlocBuilder<NotificationBloc, NotificationState>(
        buildWhen: (p, c) =>
            p.notifications != c.notifications ||
            p.unreadCount != c.unreadCount,
        builder: (context, state) {
          final enabled =
              state.unreadCount > 0 ||
              state.notifications.any((n) => !n.isRead);
          if (!enabled) return const SizedBox.shrink();
          return DsButton.ghost(
            label: tr.nfMarkAllRead,
            onPressed: () {
              HapticFeedback.selectionClick();
              context.read<NotificationBloc>().add(
                const OnMarkAllNotificationsRead(),
              );
            },
          );
        },
      ),
      child: BlocBuilder<NotificationBloc, NotificationState>(
        buildWhen: (prev, curr) =>
            prev.status != curr.status ||
            prev.notifications != curr.notifications ||
            prev.hasMore != curr.hasMore,
        builder: (context, state) => CustomScrollView(
          clipBehavior: Clip.none,
          controller: _scrollCtrl,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: _refresh),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                ds.space.md,
                MediaQuery.paddingOf(context).top,
                ds.space.md,
                bottomInset,
              ),
              sliver: SliverToBoxAdapter(child: _content(state)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(NotificationState state) {
    final tr = context.tr;
    final ds = context.ds;

    final loading =
        state.status == NotificationStatus.initial ||
        state.status == NotificationStatus.loading;
    if (loading) return const NotificationSkeleton();

    if (state.status == NotificationStatus.failure &&
        state.notifications.isEmpty) {
      return DsErrorView(
        title: tr.nfErrorTitle,
        message: tr.nfErrorBody,
        icon: PhosphorIconsRegular.wifiSlash,
        retryLabel: tr.retry,
        onRetry: () => context.read<NotificationBloc>().add(
          const OnNotificationInitial(force: true),
        ),
      );
    }

    final switcher = DsSegmentedControl(
      segments: [DsSegment(tr.nfAll), DsSegment(tr.nfUnread)],
      selectedIndex: _unreadOnly ? 1 : 0,
      onChanged: (i) {
        HapticFeedback.selectionClick();
        setState(() => _unreadOnly = i == 1);
      },
    );

    final shown = _unreadOnly
        ? state.notifications.where((n) => !n.isRead).toList()
        : state.notifications;

    if (shown.isEmpty) {
      final noUnread = _unreadOnly && state.notifications.isNotEmpty;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ds.space.md,
        children: [
          switcher,
          DsEmptyView(
            icon: PhosphorIconsRegular.check,
            title: noUnread ? tr.nfNoUnreadTitle : tr.nfEmptyTitle,
            message: noUnread ? tr.nfNoUnreadBody : tr.nfEmptyBody,
          ),
        ],
      );
    }

    final clock = getIt<BusinessClock>();
    int age(DateTime? d) => d == null ? 99 : clock.daysAgo(d);
    final today = shown.where((n) => age(n.createdAt) == 0).toList();
    final yesterday = shown.where((n) => age(n.createdAt) == 1).toList();
    final earlier = shown.where((n) => age(n.createdAt) > 1).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ds.space.md,
      children: [
        switcher,
        if (today.isNotEmpty) _Group(tr.nfToday, today, _open, _read),
        if (yesterday.isNotEmpty)
          _Group(tr.nfYesterday, yesterday, _open, _read),
        if (earlier.isNotEmpty) _Group(tr.nfEarlier, earlier, _open, _read),
        if (state.hasMore)
          Padding(
            padding: EdgeInsets.symmetric(vertical: ds.space.md),
            child: const Center(child: DsSpinner()),
          ),
      ],
    );
  }
}

/// One day section: header plus its rows in a divided card.
class _Group extends StatelessWidget {
  final String title;
  final List<NotificationItem> items;
  final ValueChanged<NotificationItem> onOpen;
  final ValueChanged<NotificationItem> onRead;

  const _Group(this.title, this.items, this.onOpen, this.onRead);

  @override
  Widget build(BuildContext context) {
    return DsList(
      header: DsListHeader(title: title),
      hasBackground: true,
      hasDivider: true,
      spacing: DsSpace.zero,
      children: [
        for (final item in items)
          NotificationRow(
            key: ValueKey(item.id),
            item: item,
            onTap: () => onOpen(item),
            onMarkRead: () => onRead(item),
          ),
      ],
    );
  }
}
