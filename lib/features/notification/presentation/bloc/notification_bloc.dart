import 'dart:async';

import 'package:amana_pos/common/services/local/local_storage.dart';
import 'package:amana_pos/config/constants.dart';
import 'package:amana_pos/features/login/domain/user_error_text.dart';
import 'package:amana_pos/features/notification/data/models/notification_item.dart';
import 'package:amana_pos/features/notification/domain/usecase/notification_usecases.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'notification_event.dart';
part 'notification_state.dart';

const _kUnreadCountKey = 'notification_unread_count';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationUseCases useCases;
  final CacheStorage cacheStorage;

  bool _isLoadingUnreadCount = false;

  NotificationBloc({required this.useCases, required this.cacheStorage})
    : super(NotificationState.initial()) {
    on<OnNotificationInitial>(_onInit);
    on<OnLoadMoreNotifications>(_onLoadMore);
    on<OnMarkNotificationRead>(_onMarkRead);
    on<OnMarkAllNotificationsRead>(_onMarkAllRead);
    on<OnLoadUnreadCount>(_onLoadUnreadCount);
    on<OnNotificationReset>(_onReset);
  }

  Future<void> _onReset(
    OnNotificationReset event,
    Emitter<NotificationState> emit,
  ) async {
    _isLoadingUnreadCount = false;
    emit(NotificationState.initial());
    // The cached count belongs to the previous account: left in place, the
    // next user's badge starts from it (and shows it until the server answers).
    _clearingCache = () async {
      try {
        await cacheStorage.save(_kUnreadCountKey, null);
      } catch (_) {}
    }();
    await _clearingCache;
  }

  /// A load that follows a reset must not read the cached count before the
  /// reset has removed it.
  Future<void> _clearingCache = Future<void>.value();

  Future<void> _onInit(
    OnNotificationInitial event,
    Emitter<NotificationState> emit,
  ) async {
    if (state.status == NotificationStatus.loading || state.isRefreshing) {
      return;
    }
    if (!event.force &&
        state.status == NotificationStatus.success &&
        state.notifications.isNotEmpty) {
      return;
    }

    // With a list already on screen, reload behind it: no skeleton flash.
    final silent = state.notifications.isNotEmpty;
    emit(
      silent
          ? state.copyWith(isRefreshing: true, clearError: true)
          : state.copyWith(
              status: NotificationStatus.loading,
              clearError: true,
            ),
    );

    final result = await useCases.getNotifications(cursor: true);
    if (emit.isDone) return;

    result.fold(
      (error) => emit(
        silent
            ? state.copyWith(isRefreshing: false, error: userErrorText(error))
            : state.copyWith(
                status: NotificationStatus.failure,
                error: userErrorText(error),
              ),
      ),
      (response) {
        emit(
          state.copyWith(
            status: NotificationStatus.success,
            notifications: response.results,
            currentPage: 1,
            nextCursor: response.next,
            clearNextCursor: response.next == null,
            hasMore: response.hasMore,
            clearError: true,
            isRefreshing: false,
          ),
        );
        add(const OnLoadUnreadCount());
      },
    );
  }

  Future<void> _onLoadMore(
    OnLoadMoreNotifications event,
    Emitter<NotificationState> emit,
  ) async {
    if (!state.hasMore) return;
    if (state.status == NotificationStatus.loadingMore) return;

    emit(state.copyWith(status: NotificationStatus.loadingMore));

    final nextPage = state.currentPage + 1;
    final result = await useCases.getNotifications(
      cursor: true,
      cursorUrl: state.nextCursor,
    );

    if (emit.isDone) return;
    result.fold(
      (error) => emit(
        state.copyWith(
          status: NotificationStatus.success,
          error: userErrorText(error),
        ),
      ),
      (response) {
        if (!emit.isDone) {
          emit(
            state.copyWith(
              status: NotificationStatus.success,
              notifications: [
                ...state.notifications,
                // New items arriving between pages shift the offset, so a page
                // can repeat rows we already hold; keep ids unique.
                ...response.results.where(
                  (n) => !state.notifications.any((o) => o.id == n.id),
                ),
              ],
              currentPage: nextPage,
              nextCursor: response.next,
              clearNextCursor: response.next == null,
              hasMore: response.hasMore,
              clearError: true,
            ),
          );
        }
      },
    );
  }

  Future<void> _onMarkRead(
    OnMarkNotificationRead event,
    Emitter<NotificationState> emit,
  ) async {
    final wasUnread = state.notifications.any(
      (n) => n.id == event.id && !n.isRead,
    );
    if (!wasUnread) return;

    final updated = state.notifications
        .map((n) => n.id == event.id ? n.copyWith(isRead: true) : n)
        .toList();

    final newCount = (state.unreadCount - 1).clamp(0, state.unreadCount);

    emit(state.copyWith(notifications: updated, unreadCount: newCount));

    unawaited(_persistCount(newCount));

    final result = await useCases.markRead(event.id);
    if (result.isRight() || emit.isDone) return;

    // The server did not take it: put it back, so a refresh does not make
    // the notification silently unread again.
    emit(
      state.copyWith(
        notifications: [
          for (final n in state.notifications)
            n.id == event.id ? n.copyWith(isRead: false) : n,
        ],
        unreadCount: state.unreadCount + 1,
      ),
    );
    unawaited(_persistCount(state.unreadCount));
  }

  Future<void> _onMarkAllRead(
    OnMarkAllNotificationsRead event,
    Emitter<NotificationState> emit,
  ) async {
    final previous = state.notifications;
    final previousCount = state.unreadCount;
    final updated = previous.map((n) => n.copyWith(isRead: true)).toList();

    emit(state.copyWith(notifications: updated, unreadCount: 0));

    unawaited(_persistCount(0));

    final result = await useCases.markAllRead();
    if (result.isRight() || emit.isDone) return;

    // Not saved on the server: bring back what was unread.
    final wasUnread = {
      for (final n in previous)
        if (!n.isRead) n.id,
    };
    emit(
      state.copyWith(
        notifications: [
          for (final n in state.notifications)
            wasUnread.contains(n.id) ? n.copyWith(isRead: false) : n,
        ],
        unreadCount: previousCount,
      ),
    );
    unawaited(_persistCount(previousCount));
  }

  Future<void> _onLoadUnreadCount(
    OnLoadUnreadCount event,
    Emitter<NotificationState> emit,
  ) async {
    if (_isLoadingUnreadCount) return;
    _isLoadingUnreadCount = true;
    try {
      // The endpoint is business-scoped: with no token (signed out) or no
      // business stored yet (a sign-in still loading it) the server can only
      // answer "No active business found". The caller asks again once the
      // business is known.
      final token = await cacheStorage.getValue(Constants.authToken);
      final tenant = await cacheStorage.getValue(Constants.xTenantID);
      if (token == null || token.isEmpty || tenant == null || tenant.isEmpty) {
        return;
      }
      if (state.unreadCountStatus == NotificationUnreadCountStatus.loading) {
        return;
      }
      emit(
        state.copyWith(
          unreadCountStatus: NotificationUnreadCountStatus.loading,
        ),
      );

      await _clearingCache;
      try {
        final raw = await cacheStorage.getValue(_kUnreadCountKey);
        final cached = raw != null ? int.tryParse(raw) : null;
        if (cached != null && cached != state.unreadCount && !emit.isDone) {
          emit(state.copyWith(unreadCount: cached));
        }
      } catch (_) {}

      final result = await useCases.getUnreadCount();
      if (emit.isDone) return;
      result.fold(
        (_) {
          // Silent failure: the badge stays at the cached value, but the
          // status must leave `loading` or no later refresh can ever run.
          emit(
            state.copyWith(
              unreadCountStatus: NotificationUnreadCountStatus.failure,
            ),
          );
        },
        (count) {
          emit(
            state.copyWith(
              unreadCountStatus: NotificationUnreadCountStatus.success,
              unreadCount: count.unreadCount ?? state.unreadCount,
            ),
          );
          unawaited(_persistCount(count.unreadCount ?? 0));
        },
      );
    } finally {
      _isLoadingUnreadCount = false;
    }
  }

  Future<void> _persistCount(int count) async {
    try {
      await cacheStorage.save(_kUnreadCountKey, count.toString());
    } catch (_) {}
  }
}
