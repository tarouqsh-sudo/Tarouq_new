import 'dart:async';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'package:tarouq/app/features/chats/models/chat_list_model.dart';
import 'package:tarouq/app/features/chats/models/chat_model.dart';
import 'package:tarouq/app/features/chats/models/message_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/services/socket_service.dart';

/// Chat on the app's one socket ([SocketService]) plus Node's chat REST.
///
/// One open chat at a time: `joinChat { receiverId }` puts this socket in
/// the chat's room (live `newMessage` / `typing` / `message:read`, no
/// pushes for it) until `leaveChat`.
class ChatSocketRepo {
  ChatSocketRepo() {
    // Rooms don't survive a reconnect: re-join the open chat.
    _service.onConnected(() {
      final peer = _openPeerId;
      if (peer != null) _emitJoin(peer);
    });
  }

  final SocketService _service = SocketService.instance;
  String? _openPeerId;
  Function(String, dynamic)? _anyEventCallback;
  VoidCallback? _removeAnyListener;

  static const _chatEvents = {
    'chatStarted',
    'newMessage',
    'typing',
    'message:read',
    // 39a: someone we chat with (or we) changed name, @username or picture.
    'user:updated',
  };

  bool get isConnected => _service.isConnected;

  /// The peer of the chat this socket is in, if any.
  String? get openPeerId => _openPeerId;

  /// Makes sure the shared socket is up (no-op when it already is).
  Future<void> connect() => _service.start();

  /// Runs on every connect and reconnect (after the open chat is re-joined).
  VoidCallback onConnected(void Function() hook) => _service.onConnected(hook);

  void onAnyEvent(Function(String, dynamic) callback) {
    _anyEventCallback = callback;
    _removeAnyListener ??= _service.onAny((event, data) {
      if (_chatEvents.contains(event)) {
        log('📥 Received chat event: $event');
        _anyEventCallback?.call(event, data);
      }
    });
  }

  /// Opens the conversation with [receiverId]; the server answers this
  /// socket with `chatStarted { chatId, roomId, sender, receiver }`.
  void joinChat(String receiverId) {
    if (_openPeerId != null && _openPeerId != receiverId) leaveChat();
    _openPeerId = receiverId;
    if (_service.isConnected) {
      _emitJoin(receiverId);
    } else {
      // The connect hook joins once the socket is up.
      _service.start();
    }
  }

  void _emitJoin(String receiverId) {
    _service.emit('joinChat', {'receiverId': receiverId});
    log('🚀 joinChat receiverId=$receiverId');
  }

  /// Leaves the room of the last joinChat (chat screen closed, app paused).
  void leaveChat({bool forget = true}) {
    if (_openPeerId == null) return;
    _service.emit('leaveChat');
    log('👋 leaveChat $_openPeerId');
    if (forget) _openPeerId = null;
  }

  /// Back in the open chat after [leaveChat] with `forget: false`.
  void rejoinOpenChat() {
    final peer = _openPeerId;
    if (peer != null && _service.isConnected) _emitJoin(peer);
  }

  /// Leaves the open chat. The shared socket stays connected.
  void dispose() => leaveChat();

  /// Stores a message. Completes with the ack (`messageId`, `createdAt`,
  /// `duplicate`); throws [AckError] (`validation`, `not_in_chat`,
  /// `server`, `timeout`, `offline`).
  Future<Map<String, dynamic>> sendMessage({
    required String clientMessageId,
    required String chatId,
    required String receiverId,
    required String text,
  }) {
    log('📤 chatMessage $clientMessageId');
    return _service.emitAck('chatMessage', {
      'clientMessageId': clientMessageId,
      'chatId': chatId,
      'receiverId': receiverId,
      'message': text,
    });
  }

  /// "I read everything I received in [chatId] up to [upToMessageId]."
  Future<Map<String, dynamic>> markRead(String chatId, String upToMessageId) =>
      _service.emitAck('message:read',
          {'chatId': chatId, 'upToMessageId': upToMessageId});

  void typingStart(String chatId) =>
      _service.emit('typing:start', {'chatId': chatId});

  void typingStop(String chatId) =>
      _service.emit('typing:stop', {'chatId': chatId});

  Future<ChatListModelData> fetchChatsList(
      {required int? page, required ChatUser me, int limit = 20}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.fetchChatsList(page: page, limit: limit), {},
        method: HttpMethod.get);
    return ChatListModelData.fromJson(Map<String, dynamic>.from(res['data']), me);
  }

  /// History, always oldest → newest. No cursor: the latest [limit];
  /// [after]: newer than that id (replay); [before]: older (scroll up).
  Future<MessagesPage> fetchMessages(String chatId,
      {String? after, String? before, int limit = 50}) async {
    final res = await ApiClient().defaultRequest(
      Endpoints.fetchMessages(
          chatId: chatId, after: after, before: before, limit: limit),
      {},
      method: HttpMethod.get,
    );
    return MessagesPage.fromJson(Map<String, dynamic>.from(res));
  }

  /// `{ total, chats: [{ chatId, unread }] }`; only chats with unread
  /// messages are listed.
  Future<Map<String, dynamic>> fetchUnreadCount() async {
    final res = await ApiClient().defaultRequest(
        Endpoints.chatsUnreadCount, {},
        method: HttpMethod.get);
    return Map<String, dynamic>.from(res['data']);
  }

}
