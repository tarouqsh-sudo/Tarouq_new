import 'dart:developer';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/chats/cubits/chat_cubit.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/system_notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/core/navigation/route_observer.dart';
import 'package:tarouq/core/notifications/notification_router.dart';
import 'package:tarouq/core/notifications/notifications_controller.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/dependencies.dart';
import 'package:tarouq/main.dart';

export 'package:tarouq/core/notifications/notification_router.dart'
    show NotificationType;

// The class too: [messageHandler] starts from native code, and release
// builds can't reach a static method of a class without this ("To access
// ...FcmNotification from native code, it must be annotated").
@pragma('vm:entry-point')
class FcmNotification {
  // Track if we've already shown a notification with this ID to prevent duplicates
  static final Set<String> _processedNotificationIds = {};

  /// Pushes in the background or when the app is closed. The OS shows
  /// the notification block itself; we only set the app badge.
  @pragma('vm:entry-point')
  static Future<void> messageHandler(RemoteMessage message) async {
    log("Silent Data ${message.data}");
    if (!_firstTime(message)) return;
    await NotificationsController.setBadge(message.data['badge']);
  }

  static bool _firstTime(RemoteMessage message) {
    final id = message.messageId ??
        "${NotificationType.of(message.data) ?? ''}_${DateTime.now().second}";
    if (_processedNotificationIds.contains(id)) {
      log("Skipping duplicate notification: $id");
      return false;
    }
    _processedNotificationIds.add(id);
    return true;
  }

  /// Push data plus the sender's name from the title (chat pushes).
  static Map<String, dynamic> _dataOf(RemoteMessage message) => {
        ...message.data,
        if (message.data['senderName'] == null &&
            message.notification?.title != null)
          'senderName': message.notification!.title,
      };

  static void _handleTap(RemoteMessage message) {
    NotificationRouter.open(NotificationType.of(message.data), _dataOf(message));
  }

  /// A tap that arrived before the home screen was up.
  static RemoteMessage? _pendingTap;
  static bool _homeReady = false;

  /// Call first in main(), right after Firebase.initializeApp and before any
  /// other FirebaseMessaging call. With the UIScene lifecycle iOS doesn't
  /// pass the push that launched the app in the launch options, so
  /// getInitialMessage() is null; the plugin reports that tap as
  /// onMessageOpenedApp as soon as its channel starts, and a broadcast
  /// stream drops it unless someone is already listening.
  static void listenForTaps() {
    FirebaseMessaging.onMessageOpenedApp.listen(_onTap);
  }

  static void _onTap(RemoteMessage message) {
    log('Message clicked! while app is running');
    if (!_homeReady) {
      // Still starting: the splash would replace whatever we open now.
      _pendingTap = message;
      return;
    }
    _handleTap(message);
  }

  /// The home screen is up: open a tap that arrived while the app started.
  static void homeReady() {
    _homeReady = true;
    final tap = _pendingTap;
    _pendingTap = null;
    if (tap != null) _handleTap(tap);
  }

  static Future<void> setupInteractedMessage() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;

    if (Platform.isIOS) {
      await messaging.setForegroundNotificationPresentationOptions(
          alert: false, badge: false, sound: false);

      NotificationSettings settings = await messaging.requestPermission(
          alert: true, badge: true, sound: true);
      log('iOS Notification permission status: ${settings.authorizationStatus}');
    }

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    // Taps in the background come through listenForTaps(). A tap that
    // opened the closed app comes here where the launch options carry it.
    RemoteMessage? initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) _onTap(initialMessage);
  }

  static Future<void> _onForegroundMessage(RemoteMessage event) async {
    log("this is data object:: ${event.data.toString()}");
    if (!_firstTime(event)) return;

    final type = NotificationType.of(event.data);
    await NotificationsController.setBadge(event.data['badge']);

    if (type == NotificationType.chat) {
      // Connected but not in that chat's room: refresh the list and the
      // unread count (the message itself is fetched, not taken from the
      // push) and show a banner unless that chat is on screen.
      final chatCubit = getIt<ChatCubit>();
      chatCubit.refreshListAndUnread();
      if (chatCubit.state.openChat?.id != event.data['chatId']) {
        await NotificationsController.handleChatNotification({
          ...event.data,
          'senderName': event.notification?.title,
          'message': event.notification?.body,
        });
      }
      return;
    }

    getIt<NotificationsCubit>().onPush();
    // 44a: a new system notification: its tab's list too (the counts come
    // with the line above).
    if (type == NotificationType.broadcast) {
      getIt<SystemNotificationsCubit>().onPush();
    }
    if (event.notification == null) return;

    final groupId = NotificationRouter.groupIdOf(event.data);
    if (AppRouteObserver.isOnGroupScreen &&
        type == NotificationType.invitation &&
        groupId != null) {
      MyApp.navigatorKey.currentContext
          ?.read<GroupCubit>()
          .fetchGroupDetail(groupId);
    }

    // A join request for the duel on screen: its hosts already have it in
    // the room ("قبول طلبات", 30a), so no banner on top. The notification
    // list still counts it.
    if (type == NotificationType.joinRequest &&
        AppRouteObserver.isOnGroupScreen &&
        groupId != null &&
        MyApp.navigatorKey.currentContext?.read<GroupCubit>().state.group?.id ==
            groupId) {
      return;
    }

    // Already on the notification screen: reload the tab this push is about.
    final target = NotificationRouter.targetFor(type, event.data);
    if (target.tab != null &&
        AppRouteObserver.currentRouteName == NotificationScreen.routeName) {
      NotificationScreen.reloadTab?.call(target.tab!);
    }

    // 39a: the sender's picture, when the push carries one.
    final senderImage = event.data['senderImage']?.toString() ?? '';
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: math.Random().nextInt(10000),
        channelKey: NotificationsController.defaultChannel,
        title: event.notification?.title ?? '',
        body: event.notification?.body ?? '',
        // The icon's colour (the app's green).
        color: primaryColor,
        largeIcon: senderImage.isEmpty ? null : senderImage,
        roundedLargeIcon: senderImage.isNotEmpty,
        bigPicture: NotificationsController.iosPicture(senderImage),
        roundedBigPicture: true,
        notificationLayout: NotificationsController.layoutFor(
            NotificationLayout.Default, senderImage),
        payload: {
          for (final e in event.data.entries) e.key: e.value?.toString(),
        },
        category: NotificationCategory.Message,
      ),
    );
  }

  // Clear the processed notifications cache periodically to prevent memory leaks
  static void clearProcessedNotificationsCache() {
    _processedNotificationIds.clear();
  }
}
