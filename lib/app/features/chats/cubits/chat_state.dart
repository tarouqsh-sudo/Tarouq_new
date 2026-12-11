part of 'chat_cubit.dart';

class ChatState extends PaginatedState<Chat> {
  /// Per chat id, newest first.
  final Map<String, List<Message>> messages;

  /// Per chat id: no older messages to load.
  final Map<String, bool> messagesHasReachedMax;
  final Status messagesStatus;
  final Status startChatStatus;

  /// The conversation on screen (null until `chatStarted` for a new one).
  final Chat? openChat;

  /// Chat ids where the other person is typing.
  final Map<String, bool> typing;

  /// Unread chat messages in all chats (chat icon badge).
  final int unreadTotal;

  const ChatState({
    this.messages = const {},
    this.messagesHasReachedMax = const {},
    this.messagesStatus = Status.initial,
    this.startChatStatus = Status.initial,
    this.openChat,
    this.typing = const {},
    this.unreadTotal = 0,
    super.status,
    super.error,
    super.items,
    super.hasReachedMax,
  });

  @override
  List<Object?> get props => [
        ...super.props,
        messages,
        messagesHasReachedMax,
        messagesStatus,
        startChatStatus,
        openChat,
        typing,
        unreadTotal,
      ];

  @override
  ChatState copyWith({
    Status? status,
    dynamic error,
    List<Chat>? items,
    bool? hasReachedMax,
    Map<String, List<Message>>? messages,
    Map<String, bool>? messagesHasReachedMax,
    Status? messagesStatus,
    Status? startChatStatus,
    Chat? openChat,
    bool clearOpenChat = false,
    Map<String, bool>? typing,
    int? unreadTotal,
  }) =>
      ChatState(
        status: status ?? this.status,
        error: error ?? this.error,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
        messages: messages ?? this.messages,
        messagesHasReachedMax:
            messagesHasReachedMax ?? this.messagesHasReachedMax,
        messagesStatus: messagesStatus ?? this.messagesStatus,
        startChatStatus: startChatStatus ?? this.startChatStatus,
        openChat: clearOpenChat ? null : openChat ?? this.openChat,
        typing: typing ?? this.typing,
        unreadTotal: unreadTotal ?? this.unreadTotal,
      );
}
