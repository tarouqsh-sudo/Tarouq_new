import 'package:hive_flutter/hive_flutter.dart';

/// Chat messages typed but not yet acked by the server, kept on the phone
/// so they survive an app kill and go out (in order) on the next connect.
/// Each entry keeps its clientMessageId, so a resend is never stored twice.
class ChatOutbox {
  static const boxName = 'chat_outbox';

  Box get _box => Hive.box(boxName);

  /// Oldest first, so the server stores them in the order typed.
  List<OutboxEntry> pending() {
    final entries = _box.values
        .whereType<Map>()
        .map((m) => OutboxEntry.fromMap(Map<String, dynamic>.from(m)))
        .where((e) => !e.failed)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return entries;
  }

  List<OutboxEntry> forChat(String chatId) => _box.values
      .whereType<Map>()
      .map((m) => OutboxEntry.fromMap(Map<String, dynamic>.from(m)))
      .where((e) => e.chatId == chatId)
      .toList();

  Future<void> save(OutboxEntry entry) =>
      _box.put(entry.clientMessageId, entry.toMap());

  Future<void> remove(String clientMessageId) => _box.delete(clientMessageId);

  /// Drops every message waiting for [receiverId], e.g. a user who doesn't
  /// exist (38a).
  Future<void> removeForReceiver(String receiverId) {
    final ids = _box.values
        .whereType<Map>()
        .map((m) => OutboxEntry.fromMap(Map<String, dynamic>.from(m)))
        .where((e) => e.receiverId == receiverId)
        .map((e) => e.clientMessageId)
        .toList();
    return _box.deleteAll(ids);
  }

  Future<void> clear() => _box.clear();
}

class OutboxEntry {
  OutboxEntry({
    required this.clientMessageId,
    required this.chatId,
    required this.receiverId,
    required this.text,
    required this.createdAt,
    this.failed = false,
    this.attempts = 0,
  });

  final String clientMessageId;
  final String chatId;
  final String receiverId;
  final String text;
  final DateTime createdAt;

  /// Refused for good (validation / not_in_chat): shown with "retry".
  bool failed;
  int attempts;

  factory OutboxEntry.fromMap(Map<String, dynamic> m) => OutboxEntry(
        clientMessageId: m['clientMessageId'],
        chatId: m['chatId'],
        receiverId: m['receiverId'],
        text: m['text'],
        createdAt: DateTime.parse(m['createdAt']),
        failed: m['failed'] == true,
        attempts: m['attempts'] ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'clientMessageId': clientMessageId,
        'chatId': chatId,
        'receiverId': receiverId,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'failed': failed,
        'attempts': attempts,
      };
}
