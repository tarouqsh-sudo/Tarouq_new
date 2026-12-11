import 'dart:math';

import 'package:tarouq/app/features/chats/models/chat_model.dart';

/// Delivery state of a message. The server only knows `sent` and `read`;
/// `sending` and `failed` are the outbox's own states.
enum MessageStatus { sending, sent, read, failed }

/// One chat message, in the shape of `newMessage` and the REST history:
/// `{ _id, chatId, clientMessageId, message, sender, receiver, createdAt,
/// status, readAt }`.
class Message {
  /// The server's id (24-hex, ordered); empty while still in the outbox.
  final String id;
  final String chatId;

  /// UUID v4 made by the sender, reused on every retry (idempotency). Null
  /// on messages stored before the new chat.
  final String? clientMessageId;
  final String message;
  final ChatUser sender;
  final ChatUser receiver;
  final DateTime? createdAt;
  final MessageStatus status;
  final DateTime? readAt;

  Message({
    required this.id,
    required this.chatId,
    required this.message,
    required this.sender,
    required this.receiver,
    this.clientMessageId,
    this.createdAt,
    this.status = MessageStatus.sent,
    this.readAt,
  });

  factory Message.fromJson(Map<String, dynamic> json) => Message(
        id: json['_id']?.toString() ?? '',
        chatId: json['chatId']?.toString() ?? '',
        clientMessageId: json['clientMessageId']?.toString(),
        message: json['message']?.toString() ?? '',
        sender: ChatUser.fromJson(Map<String, dynamic>.from(json['sender'])),
        receiver:
            ChatUser.fromJson(Map<String, dynamic>.from(json['receiver'])),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
        status:
            json['status'] == 'read' ? MessageStatus.read : MessageStatus.sent,
        readAt: DateTime.tryParse(json['readAt']?.toString() ?? ''),
      );

  Message copyWith({
    String? id,
    DateTime? createdAt,
    MessageStatus? status,
    DateTime? readAt,
    ChatUser? sender,
    ChatUser? receiver,
  }) =>
      Message(
        id: id ?? this.id,
        chatId: chatId,
        clientMessageId: clientMessageId,
        message: message,
        sender: sender ?? this.sender,
        receiver: receiver ?? this.receiver,
        createdAt: createdAt ?? this.createdAt,
        status: status ?? this.status,
        readAt: readAt ?? this.readAt,
      );

  String get senderId => sender.id.toString();
  String get receiverId => receiver.id.toString();

  /// Newest first. Messages still in the outbox (no server id) sort above
  /// everything the server stored, in the order they were typed.
  static int newestFirst(Message a, Message b) {
    if (a.id.isEmpty || b.id.isEmpty) {
      if (a.id.isEmpty && b.id.isEmpty) {
        return (b.createdAt ?? DateTime.now())
            .compareTo(a.createdAt ?? DateTime.now());
      }
      return a.id.isEmpty ? -1 : 1;
    }
    return b.id.compareTo(a.id);
  }
}

/// A page of `GET /api/chats/:chatId/messages` (always oldest → newest).
class MessagesPage {
  final List<Message> data;
  final bool hasMore;
  final String? nextAfter;
  final String? nextBefore;

  MessagesPage({
    required this.data,
    required this.hasMore,
    this.nextAfter,
    this.nextBefore,
  });

  factory MessagesPage.fromJson(Map<String, dynamic> json) => MessagesPage(
        data: (json['data'] as List? ?? [])
            .map((m) => Message.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
        hasMore: json['hasMore'] == true,
        nextAfter: json['nextAfter']?.toString(),
        nextBefore: json['nextBefore']?.toString(),
      );
}

/// RFC 4122 version 4 UUID (the server rejects anything else).
String uuidV4() {
  final rnd = Random.secure();
  final b = List<int>.generate(16, (_) => rnd.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String hex(int from, int to) => b
      .sublist(from, to)
      .map((x) => x.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}
