import 'dart:async';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/notifications/models/app_notification_model.dart';
import 'package:tarouq/app/features/notifications/repo/notifications_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/secure/secure_storage.dart';
import 'package:tarouq/core/notifications/notification_router.dart';
import 'package:tarouq/core/notifications/notifications_controller.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

part 'notifications_state.dart';

/// The notification list (`GET /notifications`) and the unread counts
/// behind the bell and the app icon badge. One instance for the whole app,
/// so pushes can refresh it.
class NotificationsCubit extends Cubit<NotificationsState>
    with WidgetsBindingObserver {
  final NotificationsRepo repo;
  late final PaginationHelper<AppNotification> _pagination;

  NotificationsCubit(this.repo) : super(const NotificationsState()) {
    _pagination = PaginationHelper<AppNotification>(
        (page, _) => repo.fetchNotifications(page: page));
    WidgetsBinding.instance.addObserver(this);
  }

  /// Pushes that arrived in the background changed the counts: refresh
  /// them (and the list, if it was loaded) when the app comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) onPush();
  }

  @override
  Future<void> close() {
    WidgetsBinding.instance.removeObserver(this);
    return super.close();
  }

  Future<bool> get _loggedIn async =>
      await SecureStorage().getAccessToken() != null;

  Future<void>? _fetching;

  /// One fetch at a time: a call while one runs shares it, so the page
  /// counter can't advance twice. [quiet] refreshes in the background
  /// without blanking the list or showing an error over it.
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
      log('notifications: $e');
      if (!quiet) emit(state.copyWith(status: Status.failed));
    }
  }

  Future<void> refreshUnread() async {
    if (!await _loggedIn) return;
    try {
      applyCounts(await repo.fetchUnreadCount());
    } catch (e) {
      log('notifications unread-count: $e');
    }
  }

  /// Rows [markShownRead] already sent, so a page loaded later doesn't send
  /// them again.
  final Set<int> _sentRead = {};

  /// The user saw the الكل list: mark the unread rows it shows read on the
  /// server, and take the badges from the answer. System notifications
  /// (44a) stay unread: their own tab marks them, when one is opened or
  /// with "تعليم الكل كمقروء", and its badge would otherwise be gone as
  /// soon as the screen opens. Rows on screen keep their unread look until
  /// the list is fetched again, so the user still sees what was new.
  Future<void> markShownRead() async {
    final ids = [
      for (final n in state.items)
        if (!n.isRead &&
            n.type != NotificationType.broadcast &&
            !_sentRead.contains(n.id))
          n.id
    ];
    if (ids.isEmpty) return;
    _sentRead.addAll(ids);
    try {
      applyCounts(await repo.markRead(ids: ids));
    } catch (e) {
      log('notifications read: $e');
      _sentRead.removeAll(ids);
    }
  }

  /// A push arrived while the app is open, or the app came back to the
  /// foreground.
  void onPush() {
    unawaited(refreshUnread());
    if (state.status == Status.loaded) {
      unawaited(fetch(refresh: true, quiet: true));
    }
  }

  void clear() {
    _sentRead.clear();
    emit(const NotificationsState());
  }

  /// New counts from the server (unread-count, or any `read` answer): the
  /// bell, the System tab's badge and the app icon follow them.
  void applyCounts(UnreadCounts counts) {
    emit(state.copyWith(unread: counts));
    unawaited(NotificationsController.setBadge(counts.total));
  }
}
