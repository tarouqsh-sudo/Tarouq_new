import 'dart:convert';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tarouq/app/features/chats/view/conversation_screen.dart';
import 'package:tarouq/app/features/gifts/view/my_gifts_received_screen.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/repo/group_repo.dart';
import 'package:tarouq/app/features/group/utils/group_exit_utils.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/app/features/notifications/cubit/system_notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/app/features/post/view/post_detail_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/view/user_detail_screen.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/navigation/route_observer.dart';
import 'package:tarouq/core/routes/routing_models.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/dependencies.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/main.dart';

/// `data.type` of a push (contract C7) and `type` of a notification row.
class NotificationType {
  static const String chat = 'chat';
  static const String requestFollow = 'request_follow';
  static const String joinRequest = 'join_request';
  static const String invitation = 'invitation';
  static const String like = 'like';
  static const String comment = 'comment';
  static const String sendGift = 'send_gift';
  static const String audienceVote = 'audience_vote';
  static const String groupMembers = 'group_members';
  static const String broadcast = 'broadcast';
  static const String poolStarted = 'pool_started';

  static String? of(Map<String, dynamic> data) => data['type']?.toString();
}

/// Where a notification opens: a route, or a tab of [NotificationScreen].
class NotificationTarget {
  final String route;
  final Object? arguments;

  const NotificationTarget(this.route, {this.arguments});

  const NotificationTarget.tab(int tab)
      : route = NotificationScreen.routeName,
        arguments = tab;

  int? get tab => route == NotificationScreen.routeName && arguments is int
      ? arguments as int
      : null;
}

/// Opens what a tapped push, local banner or list row points to. Every
/// value of [data] may be a string (push) or a number (list row).
abstract class NotificationRouter {
  NotificationRouter._();

  static NotificationTarget targetFor(String? type, Map<String, dynamic> data) {
    switch (type) {
      case NotificationType.chat:
        return NotificationTarget(
          ConversationScreen.routeName,
          arguments: ConversationRouteModel(
            receiverId: data['senderId']?.toString(),
            receiverName: data['senderName']?.toString(),
            receiverImage: data['senderImage']?.toString(),
          ),
        );
      case NotificationType.joinRequest:
        return const NotificationTarget.tab(NotificationScreen.joinRequestsTab);
      case NotificationType.invitation:
        // Sent for an invitation (has a sender) and when our join request
        // was accepted (no sender): the latter opens the group.
        final hasSender = (data['senderId'] ?? data['sender_id']) != null ||
            notificationDataOf(data)['sender_id'] != null;
        final invitedGroup = groupIdOf(data);
        if (!hasSender && invitedGroup != null) {
          return NotificationTarget(GroupScreen.routeName,
              arguments: invitedGroup);
        }
        return const NotificationTarget.tab(NotificationScreen.invitationsTab);
      case NotificationType.requestFollow:
        return const NotificationTarget.tab(NotificationScreen.followersTab);
      case NotificationType.like:
      case NotificationType.comment:
        // Likes and comments are on the user's own posts; [open] loads
        // them first and picks the page of `post_id`.
        return const NotificationTarget(
          PostDetailScreen.routeName,
          arguments: {'index': 0, 'isFollowing': false},
        );
      case NotificationType.sendGift:
        return const NotificationTarget(MyGiftsReceivedScreen.routeName);
      case NotificationType.broadcast:
        // The admin's data, e.g. {"deeplink":"tarouq://groups/42"}; without
        // a link, the System tab (44a).
        return deeplinkTarget(notificationDataOf(data)['deeplink']) ??
            const NotificationTarget.tab(NotificationScreen.systemTab);
      case NotificationType.poolStarted:
      case NotificationType.audienceVote:
      case NotificationType.groupMembers:
        final groupId = groupIdOf(data);
        return groupId != null
            ? NotificationTarget(GroupScreen.routeName, arguments: groupId)
            : const NotificationTarget.tab(NotificationScreen.allTab);
      default:
        return const NotificationTarget.tab(NotificationScreen.allTab);
    }
  }

  /// Opens the post viewer on `post_id` (from a push's notificationData or
  /// a list row's data) among the user's own posts, loading up to
  /// [_postPages] pages. A post that isn't one of them (a reply to our
  /// comment on someone else's post) opens the notification list, since
  /// there's no single-post screen.
  static Future<NotificationTarget> _ownPostTarget(
      Map<String, dynamic> data) async {
    final postId = int.tryParse(
        (notificationDataOf(data)['post_id'] ?? data['post_id'])?.toString() ??
            '');
    final profile = MyApp.navigatorKey.currentContext?.read<ProfileCubit>();
    if (profile != null && postId != null) {
      try {
        for (var page = 0; page < _postPages; page++) {
          final loaded =
              profile.stream.firstWhere((s) => s.status != Status.loading);
          profile.fetchMyBlogs(refresh: page == 0);
          final state = await loaded.timeout(const Duration(seconds: 15));
          final i = state.items.indexWhere((p) => p.id == postId);
          if (i >= 0) {
            return NotificationTarget(PostDetailScreen.routeName,
                arguments: {'index': i, 'isFollowing': false});
          }
          if (state.status == Status.failed || state.hasReachedMax) break;
        }
      } catch (e) {
        log('notification: loading my posts failed: $e');
      }
    }
    return const NotificationTarget.tab(NotificationScreen.allTab);
  }

  static const _postPages = 5;

  static int? groupIdOf(Map<String, dynamic> data) => int.tryParse(
      (data['groupId'] ?? data['group_id'] ?? notificationDataOf(data)['group_id'])
              ?.toString() ??
          '');

  /// `notificationData`: a JSON string in a push, already a map in a list
  /// row (where the values sit in `data` itself).
  static Map<String, dynamic> notificationDataOf(Map<String, dynamic> data) {
    final raw = data['notificationData'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return data;
  }

  /// In-app links an admin can put in a broadcast: `tarouq://groups/{id}`,
  /// `tarouq://users/{id}`. A web link is [webLink]; anything else opens
  /// the System tab.
  static NotificationTarget? deeplinkTarget(dynamic link) {
    final uri = Uri.tryParse(link?.toString() ?? '');
    if (uri == null || uri.scheme != 'tarouq') return null;
    final parts = [if (uri.host.isNotEmpty) uri.host, ...uri.pathSegments];
    if (parts.isEmpty) return null;
    final id = parts.length > 1 ? int.tryParse(parts[1]) : null;
    switch (parts.first) {
      case 'groups':
        return id != null
            ? NotificationTarget(GroupScreen.routeName, arguments: id)
            : null;
      case 'users':
        return id != null
            ? NotificationTarget(UserDetailScreen.routeName, arguments: id)
            : null;
      default:
        return null;
    }
  }

  /// 48a: an https link in a broadcast opens in the phone's browser.
  static Uri? webLink(dynamic link) {
    final uri = Uri.tryParse(link?.toString().trim() ?? '');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return uri;
  }

  /// A broadcast's link the app can open, in the app or in the browser.
  static bool hasLink(dynamic link) =>
      deeplinkTarget(link) != null || webLink(link) != null;

  /// `is_live` of a group (48a), or null when it can't be loaded (deleted,
  /// private and not allowed, or offline).
  static Future<bool?> _groupIsLive(int groupId) async {
    try {
      return (await getIt<GroupRepo>().getGroupDetail(groupId: groupId))
          .isLive;
    } catch (e) {
      log('broadcast group link $groupId: $e');
      return null;
    }
  }

  /// 44a: a system notification was opened. It is marked read first; the
  /// System tab, when it opens (no link), shows it highlighted. One sent
  /// without a row ("store in app" off) has no id: nothing to mark.
  static void _openedSystemNotification(
      BuildContext context, NotificationTarget target, int? id) {
    if (id == null) return;
    final system = context.read<SystemNotificationsCubit>();
    system.markRead(id);
    if (target.tab == NotificationScreen.systemTab) system.highlight(id);
  }

  /// [notificationId]: the row of a system notification opened from a list
  /// (a push carries it as `notificationId`).
  static Future<void> open(String? type, Map<String, dynamic> data,
      {int? notificationId}) async {
    final context = MyApp.navigatorKey.currentContext;
    if (context == null) return;
    final isPost =
        type == NotificationType.like || type == NotificationType.comment;
    final target =
        isPost ? await _ownPostTarget(data) : targetFor(type, data);
    if (!context.mounted) return;
    if (type == NotificationType.broadcast) {
      final link = notificationDataOf(data)['deeplink'];
      final id = notificationId ??
          int.tryParse(data['notificationId']?.toString() ?? '');

      // 48a: a web link is marked read and opens in the browser; we stay
      // where we are.
      final web = webLink(link);
      if (web != null) {
        if (id != null) context.read<SystemNotificationsCubit>().markRead(id);
        final ok = await launchUrl(web, mode: LaunchMode.externalApplication)
            .catchError((_) => false);
        final ctx = MyApp.navigatorKey.currentContext;
        if (!ok && ctx != null && ctx.mounted) {
          AppSnackbars.showSnackBar(ctx, 'تعذر فتح الرابط', redColor);
        }
        return;
      }

      _openedSystemNotification(context, target, id);

      // 48a: a group opens only while it is live. Other group
      // notifications (pool started, invitations…) open it as before.
      if (target.route == GroupScreen.routeName && target.arguments is int) {
        final live = await _groupIsLive(target.arguments as int);
        final ctx = MyApp.navigatorKey.currentContext;
        if (ctx == null || !ctx.mounted) return;
        if (live == null) {
          AppSnackbars.showSnackBar(ctx, 'المجموعة غير متاحة', redColor);
          return;
        }
        if (!live) {
          AppSnackbars.showSnackBar(ctx, 'انتهى البث', primaryColor);
          return;
        }
      }
    }
    if (isPost &&
        target.tab != null &&
        AppRouteObserver.currentRouteName == NotificationScreen.routeName) {
      // Tapped in the list itself: say why nothing opens.
      AppSnackbars.showSnackBar(context, 'تعذر فتح المنشور', primaryColor);
      return;
    }

    // A duel never opens on top of another duel's screen (one GroupCubit).
    if (target.route == GroupScreen.routeName && target.arguments is int) {
      final navigator = MyApp.navigatorKey.currentState;
      if (navigator != null) {
        await GroupExitUtils.openDuel(navigator, target.arguments as int);
      }
      return;
    }

    // In a duel we take part in, leaving asks first (chat, and an
    // invitation for a manager, open without leaving).
    if (AppRouteObserver.isOnGroupScreen) {
      try {
        final group = context.read<GroupCubit>().state.group;
        final inGroup = group != null &&
            (group.isGroupPoet ||
                group.isManager && !group.isCreator ||
                group.isJoined);
        final skipExit = type == NotificationType.chat ||
            (group?.isManager == true && type == NotificationType.invitation);
        if (inGroup && !skipExit) {
          await GroupExitUtils.showExitConfirmationDialog(context, group,
              destinationScreen: target.route, arguments: target.arguments);
          return;
        }
      } catch (e) {
        log('notification open from group: $e');
      }
    }

    final tab = target.tab;
    if (tab != null &&
        AppRouteObserver.currentRouteName == NotificationScreen.routeName &&
        NotificationScreen.refreshNotificationTab != null) {
      NotificationScreen.refreshNotificationTab!(tab);
      return;
    }
    context.go(target.route, arguments: target.arguments);
  }
}
