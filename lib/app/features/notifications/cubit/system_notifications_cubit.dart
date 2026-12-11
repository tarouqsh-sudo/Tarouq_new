import 'dart:async';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/models/app_notification_model.dart';
import 'package:tarouq/app/features/notifications/repo/notifications_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/notifications/notification_router.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

part 'system_notifications_state.dart';

/// 44a: the System tab, the notifications an admin sends from the
/// dashboard (`GET /notifications?type=broadcast`, newest first). One
/// instance for the whole app, so a push can refresh it.
class SystemNotificationsCubit extends Cubit<SystemNotificationsState>
    with WidgetsBindingObserver {
  final NotificationsRepo repo;

  /// Takes the badges from every `read` answer.
  final NotificationsCubit notifications;
  late final PaginationHelper<AppNotification> _pagination;

  SystemNotificationsCubit(this.repo, this.notifications)
      : super(const SystemNotificationsState()) {
    _pagination = PaginationHelper<AppNotification>((page, _) =>
        repo.fetchNotifications(page: page, type: NotificationType.broadcast));
    WidgetsBinding.instance.addObserver(this);
  }

  /// Broadcasts that came in the background: refresh the list when the app
  /// comes back (the counts are NotificationsCubit's).
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) onPush();
  }

  @override
  Future<void> close() {
    _highlightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    return super.close();
  }

  Timer? _highlightTimer;

  /// Shows system notification [id] highlighted for a few seconds: it was
  /// opened from its push and has no link, so the System tab opens on it.
  void highlight(int id) {
    _highlightTimer?.cancel();
    emit(state.copyWith(highlightId: id));
    _highlightTimer = Timer(const Duration(seconds: 4), () {
      if (!isClosed) emit(state.copyWith(clearHighlight: true));
    });
  }

  Future<void>? _fetching;

  /// One fetch at a time (see NotificationsCubit.fetch). [quiet] refreshes
  /// in the background without blanking the list or showing an error.
  Future<void> fetch({bool refresh = false, bool quiet = false}) =>
      _fetching ??= _fetch(refresh: refresh, quiet: quiet)
          .whenComplete(() => _fetching = null);

  Future<void> _fetch({required bool refresh, required bool quiet}) async {
    if (!quiet) {
      emit(state.copyWith(
          status: Status.loading, items: refresh ? [] : state.items));
    }
    try {
      final result = await _pagination.fetchData(refresh: refresh);
      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax));
    } on CustomDioException catch (e) {
      if (!quiet) emit(state.copyWith(status: Status.failed, error: e));
    } catch (e) {
      log('system notifications: $e');
      if (!quiet) emit(state.copyWith(status: Status.failed));
    }
  }

  /// A push arrived, or the app came back: refresh the list if it was
  /// loaded, so a new broadcast shows at the top.
  void onPush() {
    if (state.status == Status.loaded) {
      unawaited(fetch(refresh: true, quiet: true));
    }
  }

  /// The user opened system notification [id] (from a list, or its push):
  /// mark it read on the server and take every badge from the answer.
  Future<void> markRead(int id) async {
    _setRead((n) => n.id == id);
    try {
      notifications.applyCounts(await repo.markRead(ids: [id]));
    } catch (e) {
      log('system notification read: $e');
    }
  }

  /// "تعليم الكل كمقروء": every system notification, and only those; the
  /// الكل tab's other unread rows stay unread.
  Future<void> markAllRead() async {
    _setRead((_) => true);
    try {
      notifications
          .applyCounts(await repo.markRead(type: NotificationType.broadcast));
    } catch (e) {
      log('system notifications read: $e');
    }
  }

  void _setRead(bool Function(AppNotification) which) {
    if (!state.items.any((n) => !n.isRead && which(n))) return;
    emit(state.copyWith(items: [
      for (final n in state.items)
        !n.isRead && which(n) ? n.copyWith(isRead: true) : n
    ]));
  }

  void clear() {
    _highlightTimer?.cancel();
    emit(const SystemNotificationsState());
  }
}
