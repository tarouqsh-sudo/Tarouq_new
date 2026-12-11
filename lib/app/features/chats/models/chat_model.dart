/// A person on a chat payload: the server's user block
/// `{ id, name, username, image, accountRole, language }` (`id` is a
/// string; the rest may be null). Chat list peers also carry presence.
class ChatUser {
  final int id;
  final String name;
  final String image;
  final String? username;
  final String? accountRole;
  final bool? isOnline;
  final DateTime? lastSeenAt;

  ChatUser({
    required this.id,
    required this.name,
    required this.image,
    this.username,
    this.accountRole,
    this.isOnline,
    this.lastSeenAt,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      username: json['username']?.toString(),
      accountRole: json['accountRole']?.toString(),
      isOnline: json['isOnline'] is bool ? json['isOnline'] : null,
      lastSeenAt: DateTime.tryParse(json['lastSeenAt']?.toString() ?? ''),
    );
  }

  /// This person after a `user:updated { id, name, username, image }`
  /// (39a). A null image means "no picture": '' shows the placeholder.
  ChatUser withProfile(Map<String, dynamic> update) => ChatUser(
        id: id,
        name: update['name']?.toString() ?? name,
        image: update['image']?.toString() ?? '',
        username: update['username']?.toString(),
        accountRole: accountRole,
        isOnline: isOnline,
        lastSeenAt: lastSeenAt,
      );
}

/// One conversation. [sender] is always the current user and [receiver]
/// the other person (the server's `peer`).
class Chat {
  final String id;
  final String? roomId;
  final ChatUser sender;
  final ChatUser receiver;
  final String? lastMessage;
  final DateTime? lastMessageTime;

  /// Messages to me not read yet.
  final int unreadCount;

  /// Whether I sent the last message, and its `sent` / `read` status.
  final bool lastMessageIsMine;
  final String? lastMessageStatus;

  Chat({
    required this.id,
    required this.roomId,
    required this.sender,
    required this.receiver,
    this.lastMessage,
    this.lastMessageTime,
    this.unreadCount = 0,
    this.lastMessageIsMine = false,
    this.lastMessageStatus,
  });

  /// `chatStarted { chatId, roomId, sender, receiver }`: sender is me.
  factory Chat.fromChatStarted(Map<String, dynamic> json) => Chat(
        id: json['chatId'].toString(),
        roomId: json['roomId']?.toString(),
        sender: ChatUser.fromJson(Map<String, dynamic>.from(json['sender'])),
        receiver:
            ChatUser.fromJson(Map<String, dynamic>.from(json['receiver'])),
      );

  /// A `GET /api/chats` item `{ chatId, roomId, peer, lastMessage,
  /// unreadCount, updatedAt }`.
  factory Chat.fromListItem(Map<String, dynamic> json, ChatUser me) {
    final last = json['lastMessage'] is Map
        ? Map<String, dynamic>.from(json['lastMessage'])
        : null;
    return Chat(
      id: json['chatId'].toString(),
      roomId: json['roomId']?.toString(),
      sender: me,
      receiver: ChatUser.fromJson(Map<String, dynamic>.from(json['peer'])),
      lastMessage: last?['text']?.toString(),
      lastMessageTime: DateTime.tryParse(
              last?['createdAt']?.toString() ?? '') ??
          DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      unreadCount: int.tryParse(json['unreadCount']?.toString() ?? '') ?? 0,
      lastMessageIsMine: last?['senderId']?.toString() == me.id.toString(),
      lastMessageStatus: last?['status']?.toString(),
    );
  }

  Chat copyWith({
    String? lastMessage,
    DateTime? lastMessageTime,
    int? unreadCount,
    bool? lastMessageIsMine,
    String? lastMessageStatus,
    ChatUser? sender,
    ChatUser? receiver,
  }) =>
      Chat(
        id: id,
        roomId: roomId,
        sender: sender ?? this.sender,
        receiver: receiver ?? this.receiver,
        lastMessage: lastMessage ?? this.lastMessage,
        lastMessageTime: lastMessageTime ?? this.lastMessageTime,
        unreadCount: unreadCount ?? this.unreadCount,
        lastMessageIsMine: lastMessageIsMine ?? this.lastMessageIsMine,
        lastMessageStatus: lastMessageStatus ?? this.lastMessageStatus,
      );

  // Helper getters
  String get senderId => sender.id.toString();
  String get receiverId => receiver.id.toString();
  String get senderName => sender.name;
  /// The server may not know the name yet (null): show a placeholder.
  String get receiverName =>
      receiver.name.isEmpty ? 'مستخدم #${receiver.id}' : receiver.name;
  String get senderImage => sender.image;
  String get receiverImage => receiver.image;
}
