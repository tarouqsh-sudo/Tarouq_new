import 'dart:io' show Platform;

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/material.dart';
import 'package:tarouq/core/notifications/notification_router.dart';
import 'package:tarouq/core/styles/style.dart';

class NotificationsController {
  /// The channel the server's pushes use on Android (high importance,
  /// default sound). Also used for banners of pushes in the foreground.
  static const String defaultChannel = 'tarouq_default';

  /// iOS shows a banner's picture only as an attachment, and its plugin
  /// core (IosAwnCore 0.10) attaches one only with the BigPicture layout
  /// and drops `largeIcon` unless `bigPicture` is set. So on iOS the
  /// sender's [picture] (39a) goes in `bigPicture`; Android keeps the
  /// round large icon and its [layout].
  static NotificationLayout layoutFor(
          NotificationLayout layout, String? picture) =>
      iosPicture(picture) != null ? NotificationLayout.BigPicture : layout;

  /// The [picture] for `bigPicture` on iOS, else null (see [layoutFor]).
  static String? iosPicture(String? picture) =>
      Platform.isIOS && (picture ?? '').isNotEmpty ? picture : null;

  static Future<void> initializeLocalNotifications() async {
    await AwesomeNotifications().initialize(
      // The white mic: Android paints a notification's small icon from its
      // transparency only, so the full-colour app icon showed as a square.
      'resource://drawable/ic_stat_notification',
      // null,
      [
        NotificationChannel(
          channelKey: defaultChannel,
          channelName: 'Tarouq',
          channelDescription: 'طاروق',
          importance: NotificationImportance.High,
          defaultRingtoneType: DefaultRingtoneType.Notification,
          playSound: true,
          channelShowBadge: true,
        ),
        NotificationChannel(
          channelGroupKey: 'inbox_category',
          channelKey: 'inbox',
          channelName: 'inbox',
          channelDescription: 'inbox Channel',
          importance: NotificationImportance.Max,
          ledColor: Colors.white,
          channelShowBadge: false,
          locked: true,
          defaultRingtoneType: DefaultRingtoneType.Notification,
        ),
      ],
      channelGroups: [
        NotificationChannelGroup(
            channelGroupKey: 'inbox_category',
            channelGroupName: 'inbox category'),
      ],
      debug: true,
    );
  }

  static Future<void> initializeNotificationsEventListeners() async {
    // Only after at least the action method is set, the notification events are delivered
    AwesomeNotifications().setListeners(
        onActionReceivedMethod: NotificationsController.onActionReceivedMethod,
        onNotificationCreatedMethod:
            NotificationsController.onNotificationCreatedMethod,
        onNotificationDisplayedMethod:
            NotificationsController.onNotificationDisplayedMethod,
        onDismissActionReceivedMethod:
            NotificationsController.onDismissActionReceivedMethod);
  }

  /// Use this method to detect when a new notification or a schedule is created
  static Future<void> onNotificationCreatedMethod(
      ReceivedNotification receivedNotification) async {}

  /// Use this method to detect every time that a new notification is displayed
  static Future<void> onNotificationDisplayedMethod(
      ReceivedNotification receivedNotification) async {}

  /// Use this method to detect if the user dismissed a notification
  static Future<void> onDismissActionReceivedMethod(
      ReceivedAction receivedAction) async {}

  /// Use this method to detect when the user taps on a notification or action button
  static Future<void> onActionReceivedMethod(
      ReceivedAction receivedAction) async {
    // Always ensure that all plugins was initialized
    WidgetsFlutterBinding.ensureInitialized();

    bool isSilentAction = receivedAction.actionType == ActionType.SilentAction;

    // SilentBackgroundAction runs on background thread and cannot show
    // UI/visual elements
    if (receivedAction.actionType != ActionType.SilentBackgroundAction) {
      switch (receivedAction.channelKey) {
        case 'inbox':
        case defaultChannel:
          await inboxNotificationAction(receivedAction);
          break;

        default:
          if (isSilentAction) {
            break;
          }
      }
    }
  }

  /// A tapped local banner: its payload is the push's data.
  static Future<void> inboxNotificationAction(
      ReceivedAction receivedAction) async {
    final payload = receivedAction.payload;
    if (payload == null) return;
    await NotificationRouter.open(
        payload['type'], Map<String, dynamic>.from(payload));
  }

  /// The app icon badge from a push's `data.badge` (unread notifications +
  /// unread chat messages, counted by the server when it sent the push).
  static Future<void> setBadge(dynamic badge) async {
    final n = int.tryParse(badge?.toString() ?? '');
    if (n == null) return;
    await AwesomeNotifications().setGlobalBadgeCounter(n);
  }

  /// In-app banner for a chat push received in the foreground; one row
  /// per chat.
  static Future<void> handleChatNotification(Map<String, dynamic> data) async {
    final String senderId = data['senderId']?.toString() ?? '';
    final String groupKey = 'chat:${data['chatId'] ?? senderId}';
    final String newMessage = data['message'] ?? '';

    final String messageBody = newMessage;
    await AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: DateTime.now().millisecondsSinceEpoch % 100000,
        channelKey: 'inbox',
        groupKey: groupKey,
        title: "رسائل من ${data['senderName'] ?? ''}",
        body: messageBody,
        summary: '${data['senderName'] ?? ''} رسائل من',
        notificationLayout: layoutFor(
            NotificationLayout.Messaging, data['senderImage']?.toString()),
        category: NotificationCategory.Message,
        // The icon's colour (the app's green).
        color: primaryColor,
        // 39a: the sender's picture, when the push carries one.
        largeIcon: (data['senderImage']?.toString() ?? '').isEmpty
            ? null
            : data['senderImage'].toString(),
        roundedLargeIcon: (data['senderImage']?.toString() ?? '').isNotEmpty,
        bigPicture: iosPicture(data['senderImage']?.toString()),
        roundedBigPicture: true,
        payload: {
          'type': NotificationType.chat,
          'senderId': senderId,
          'senderName': data['senderName']?.toString() ?? '',
          'senderImage': data['senderImage']?.toString() ?? '',
          'chatId': data['chatId']?.toString() ?? '',
        },
      ),
    );
  }
}
