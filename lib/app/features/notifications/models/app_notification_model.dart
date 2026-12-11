import 'dart:convert';

import 'package:tarouq/core/utils/date_util.dart';

/// One row of `GET /notifications`.
class AppNotification {
  final int id;
  final String type;
  final String title;
  final String description;

  /// Type-specific values, e.g. `post_id` for a like.
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.data,
    required this.isRead,
    this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'],
        type: json['type']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        data: _map(json['data']),
        isRead: json['is_read'] == true || json['is_read'] == 1,
        createdAt: parseServerUtc(json['created_at']?.toString()),
      );

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        type: type,
        title: title,
        description: description,
        data: data,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );

  static Map<String, dynamic> _map(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return {};
  }
}

class AppNotificationPage {
  final List<AppNotification> data;
  final int total;

  AppNotificationPage({required this.data, required this.total});

  factory AppNotificationPage.fromJson(Map<String, dynamic> json) =>
      AppNotificationPage(
        data: (json['data'] as List? ?? [])
            .map((e) => AppNotification.fromJson(e))
            .toList(),
        total: json['total'] ?? 0,
      );
}

/// `{ notifications, system, chats, total }` from `unread-count` and
/// `read`.
class UnreadCounts {
  /// Every unread notification, system ones included (the bell).
  final int notifications;

  /// 44a: unread system notifications (admin broadcasts) only: the System
  /// tab's badge. Already part of [notifications].
  final int system;
  final int chats;

  /// notifications + chats: the app icon badge.
  final int total;

  const UnreadCounts(
      {this.notifications = 0, this.system = 0, this.chats = 0, this.total = 0});

  factory UnreadCounts.fromJson(Map<String, dynamic> json) => UnreadCounts(
        notifications: _int(json['notifications']),
        system: _int(json['system']),
        chats: _int(json['chats']),
        total: _int(json['total']),
      );

  static int _int(dynamic v) => int.tryParse(v?.toString() ?? '') ?? 0;
}
