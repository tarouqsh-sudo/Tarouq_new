import 'dart:async';
import 'dart:developer';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/database/secure/secure_storage.dart';
import 'package:tarouq/core/services/socket_service.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../repo/chat_outbox.dart';
import '../repo/chat_socket_repo.dart';

part 'chat_state.dart';

/// Private chat (integration guide 03).
///
/// * Sending goes through a persisted outbox: a UUID v4 per message, kept
///   on every retry, sent in order with an ack. The same clientMessageId is
///   stored once by the server, so a retry after a lost ack is harmless.
/// * Messages are merged by clientMessageId and server `_id`, so the ack,
///   the own `newMessage` and a replay never show a message twice.
/// * After every (re)connect: re-join the open chat, replay what was missed
///   (`after=<cursor>`), flush the outbox, refresh the list and unread
///   count.
class ChatCubit extends Cubit<ChatState> with WidgetsBindingObserver {
  final ChatSocketRepo socketRepo;
  final UserBox user;
  final SecureStorage secureStorage;
  final ChatOutbox _outbox = ChatOutbox();

  late final PaginationHelper<Chat> _chatsPaginationHelper;
  String? _currentQuery;

  /// Per chat: the newest server `_id` received from the server (never the
  /// ack's messageId: a peer message stored just before ours, while we were
  /// offline, would be skipped).
  final Map<String, String> _cursors = {};

  /// Per chat: the oldest loaded `_id`, for scrolling up.
  final Map<String, String> _oldest = {};

  String? _openChatId;
  bool _listening = false;
  bool _flushing = false;
  bool _foreground = true;
  Timer? _flushRetry;
  Timer? _readTimer;
  final Map<String, Timer> _typingTimers = {};
  String? _lastReadSent;

  /// 38a: `joinChat` refusals, handled here instead of the app-wide toast.
  StreamSubscription<SocketError>? _joinErrors;
  VoidCallback? _releaseJoinErrors;
  final _openChatErrors = StreamController<SocketErrorCode>.broadcast();

  /// The open conversation couldn't be opened: `not_found` (the user
  /// doesn't exist) or another server error. The screen says so, and
  /// closes on `not_found`.
  Stream<SocketErrorCode> get openChatErrors => _openChatErrors.stream;

  static const int maxMessageLength = 4000;

  ChatCubit({
    required this.socketRepo,
    required this.user,
    required this.secureStorage,
  }) : super(const ChatState()) {
    _chatsPaginationHelper = PaginationHelper<Chat>(
      (page, params) => socketRepo.fetchChatsList(page: page, me: _me),
    );
  }

  ChatUser get _me {
    final u = user.getUser();
    return ChatUser(id: u?.id ?? 0, name: u?.name ?? '', image: u?.image ?? '');
  }

  bool _isMine(Message m) => m.senderId == _me.id.toString();

  static void _log(String m) => debugPrint('💬 [Chat] $m');

  Future<void> initializeSocket() async {
    await socketRepo.connect();
    _setupSocketListeners();
  }

  // ---------------------------------------------------------------- list

  Future<void> fetchChatsList({bool refresh = false}) async {
    emit(state.copyWith(
        status: Status.loading, items: refresh ? [] : state.items));
    try {
      final result = await _chatsPaginationHelper.fetchData(refresh: refresh);
      emit(state.copyWith(
          status: Status.loaded,
          items: _filtered(result.data),
          hasReachedMax: result.hasReachedMax));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(status: Status.failed));
    }
  }

  /// The server has no chat search: filter the loaded chats by name.
  Future<void> searchChats(String query) async {
    _currentQuery = query.trim().isEmpty ? null : query.trim();
    emit(state.copyWith(items: _filtered(_chatsPaginationHelper.data)));
  }

  List<Chat> _filtered(List<Chat> chats) {
    final q = _currentQuery;
    if (q == null) return chats;
    return chats
        .where((c) =>
            c.receiverName.contains(q) ||
            (c.receiver.username?.contains(q) ?? false))
        .toList();
  }

  Future<void> refreshUnreadCount() async {
    try {
      final data = await socketRepo.fetchUnreadCount();
      emit(state.copyWith(
          unreadTotal: int.tryParse(data['total']?.toString() ?? '') ?? 0));
    } catch (e) {
      _log('unread count failed: $e');
    }
  }

  /// Foreground chat push / resume: the list has no live events for chats
  /// we aren't in.
  Future<void> refreshListAndUnread() async {
    await Future.wait([fetchChatsList(refresh: true), refreshUnreadCount()]);
  }

  // ---------------------------------------------------------------- open

  /// Opens the conversation with [peerId]. The chat id comes back in
  /// `chatStarted` (one chat per pair of users).
  Future<void> openChat(String peerId,
      {Chat? knownChat, String? peerName, String? peerImage}) async {
    await initializeSocket();
    _openChatId = knownChat?.id;
    _openPeerName = peerName;
    _openPeerImage = peerImage;
    _lastReadSent = null;
    emit(state.copyWith(openChat: knownChat, clearOpenChat: knownChat == null));
    if (knownChat != null) unawaited(_loadOpenChat(knownChat.id));
    socketRepo.joinChat(peerId);
  }

  void closeChat() {
    socketRepo.leaveChat();
    _openChatId = null;
    _readTimer?.cancel();
    emit(state.copyWith(clearOpenChat: true));
  }

  /// Replay after a cursor when we have messages, else the latest page.
  Future<void> _loadOpenChat(String chatId) async {
    _showOutbox(chatId);
    if (_cursors[chatId] != null) {
      await _replay(chatId);
    } else {
      await _loadLatest(chatId);
    }
  }

  Future<void> _loadLatest(String chatId) async {
    emit(state.copyWith(messagesStatus: Status.loading));
    try {
      final page = await socketRepo.fetchMessages(chatId, limit: 50);
      _mergeAll(chatId, page.data);
      if (page.nextBefore != null) _oldest[chatId] = page.nextBefore!;
      emit(state.copyWith(
        messagesStatus: Status.loaded,
        messagesHasReachedMax: {
          ...state.messagesHasReachedMax,
          chatId: !page.hasMore
        },
      ));
    } catch (e) {
      _log('load latest failed: $e');
      emit(state.copyWith(messagesStatus: Status.failed));
    }
  }

  /// Everything newer than the cursor, page by page.
  Future<void> _replay(String chatId) async {
    var after = _cursors[chatId];
    try {
      while (after != null) {
        final page =
            await socketRepo.fetchMessages(chatId, after: after, limit: 100);
        _mergeAll(chatId, page.data);
        if (!page.hasMore || page.nextAfter == null) break;
        after = page.nextAfter;
      }
    } on CustomDioException catch (e) {
      if (e.response?.statusCode == 400) {
        // Invalid cursor: start again from the latest page.
        _cursors.remove(chatId);
        await _loadLatest(chatId);
      }
    } catch (e) {
      _log('replay failed: $e');
    }
  }

  /// Scroll up: older than the oldest loaded message.
  Future<void> fetchOlderMessages(String chatId) async {
    final before = _oldest[chatId];
    if (before == null || state.messagesStatus == Status.loading) return;
    emit(state.copyWith(messagesStatus: Status.loading));
    try {
      final page =
          await socketRepo.fetchMessages(chatId, before: before, limit: 50);
      _mergeAll(chatId, page.data, updateCursor: false);
      if (page.nextBefore != null) _oldest[chatId] = page.nextBefore!;
      emit(state.copyWith(
        messagesStatus: Status.loaded,
        messagesHasReachedMax: {
          ...state.messagesHasReachedMax,
          chatId: !page.hasMore
        },
      ));
    } catch (e) {
      emit(state.copyWith(messagesStatus: Status.failed));
    }
  }

  // ---------------------------------------------------------------- send

  /// Queues [text] in the outbox and sends it as soon as possible.
  Future<void> send(String text) async {
    final chat = state.openChat;
    final trimmed = text.trim();
    if (chat == null || trimmed.isEmpty) {
      _log('send skipped: ${chat == null ? 'no open chat' : 'empty'}');
      return;
    }
    final entry = OutboxEntry(
      clientMessageId: uuidV4(),
      chatId: chat.id,
      receiverId: chat.receiverId,
      text: trimmed,
      createdAt: DateTime.now(),
    );
    await _outbox.save(entry); // persisted before the first emit
    _log('queued ${entry.clientMessageId}');
    _upsert(_fromOutbox(entry, chat));
    unawaited(flush());
  }

  /// A failed message: send again (same clientMessageId).
  Future<void> retry(Message message) async {
    final id = message.clientMessageId;
    if (id == null) return;
    final entry = _outbox.forChat(message.chatId).where(
        (e) => e.clientMessageId == id);
    if (entry.isEmpty) return;
    final e = entry.first
      ..failed = false
      ..attempts = 0;
    await _outbox.save(e);
    _upsert(message.copyWith(status: MessageStatus.sending));
    unawaited(flush());
  }

  /// A failed message the user doesn't want any more.
  Future<void> discard(Message message) async {
    final id = message.clientMessageId;
    if (id != null) await _outbox.remove(id);
    final list = List<Message>.from(state.messages[message.chatId] ?? [])
      ..removeWhere((m) => m.clientMessageId == id && m.id.isEmpty);
    emit(state.copyWith(messages: {...state.messages, message.chatId: list}));
  }

  /// Sends the outbox in order, one at a time.
  Future<void> flush() async {
    if (_flushing || !socketRepo.isConnected) return;
    _flushing = true;
    _log('flush: ${_outbox.pending().length} pending');
    try {
      for (final e in _outbox.pending()) {
        try {
          final ack = await socketRepo.sendMessage(
            clientMessageId: e.clientMessageId,
            chatId: e.chatId,
            receiverId: e.receiverId,
            text: e.text,
          );
          await _outbox.remove(e.clientMessageId);
          _markAcked(e, ack);
        } on AckError catch (err) {
          if (err.code.isRetryable) {
            e.attempts++;
            await _outbox.save(e);
            _log('send ${e.clientMessageId} will retry (${err.code})');
            _flushRetry?.cancel();
            _flushRetry = Timer(const Duration(seconds: 5), flush);
            break; // keep the order; retried on the next connect / tick
          }
          _log('send ${e.clientMessageId} refused: ${err.code}');
          e.failed = true;
          await _outbox.save(e);
          _setStatus(e.chatId, e.clientMessageId, MessageStatus.failed);
          if (err.code == SocketErrorCode.notInChat) {
            unawaited(fetchChatsList(refresh: true));
          }
        }
      }
    } finally {
      _flushing = false;
    }
  }

  void _markAcked(OutboxEntry e, Map<String, dynamic> ack) {
    final list = List<Message>.from(state.messages[e.chatId] ?? []);
    final i = list.indexWhere(
        (m) => m.clientMessageId == e.clientMessageId && m.id.isEmpty);
    if (i == -1) return; // the server copy (newMessage) is already there
    final messageId = ack['messageId']?.toString() ?? '';
    if (messageId.isNotEmpty && list.any((m) => m.id == messageId)) {
      list.removeAt(i);
    } else {
      list[i] = list[i].copyWith(
        id: messageId,
        createdAt: DateTime.tryParse(ack['createdAt']?.toString() ?? ''),
        status: MessageStatus.sent,
      );
    }
    list.sort(Message.newestFirst);
    emit(state.copyWith(messages: {...state.messages, e.chatId: list}));
    _touchChatRow(e.chatId, e.text, mine: true, status: 'sent');
  }

  Message _fromOutbox(OutboxEntry e, Chat chat) => Message(
        id: '',
        chatId: e.chatId,
        clientMessageId: e.clientMessageId,
        message: e.text,
        sender: chat.sender,
        receiver: chat.receiver,
        createdAt: e.createdAt,
        status: e.failed ? MessageStatus.failed : MessageStatus.sending,
      );

  /// Messages still in the outbox of [chatId] (after an app restart).
  void _showOutbox(String chatId) {
    final chat = state.openChat;
    if (chat == null) return;
    for (final e in _outbox.forChat(chatId)) {
      _upsert(_fromOutbox(e, chat));
    }
  }

  void _setStatus(String chatId, String clientMessageId, MessageStatus s) {
    final list = List<Message>.from(state.messages[chatId] ?? []);
    final i = list.indexWhere((m) => m.clientMessageId == clientMessageId);
    if (i == -1) return;
    list[i] = list[i].copyWith(status: s);
    emit(state.copyWith(messages: {...state.messages, chatId: list}));
  }

  // ---------------------------------------------------------------- merge

  /// One bubble per clientMessageId / server id; newest first.
  void _upsert(Message m, {bool updateCursor = true}) {
    final list = List<Message>.from(state.messages[m.chatId] ?? []);
    final cid = m.clientMessageId;
    var i = cid == null ? -1 : list.indexWhere((x) => x.clientMessageId == cid);
    if (i == -1 && m.id.isNotEmpty) {
      i = list.indexWhere((x) => x.id == m.id);
    }
    if (i == -1) {
      list.add(m);
    } else {
      // Keep a "read" we already know about.
      final old = list[i];
      list[i] = old.status == MessageStatus.read && m.status == MessageStatus.sent
          ? m.copyWith(status: MessageStatus.read, readAt: old.readAt)
          : m;
    }
    list.sort(Message.newestFirst);
    if (updateCursor && m.id.isNotEmpty) {
      final cur = _cursors[m.chatId];
      if (cur == null || m.id.compareTo(cur) > 0) _cursors[m.chatId] = m.id;
    }
    emit(state.copyWith(messages: {...state.messages, m.chatId: list}));
  }

  void _mergeAll(String chatId, List<Message> messages,
      {bool updateCursor = true}) {
    for (final m in messages) {
      _upsert(m, updateCursor: updateCursor);
    }
    if (chatId == _openChatId) _scheduleRead();
  }

  /// Moves the chat to the top with its new last message.
  void _touchChatRow(String chatId, String text,
      {required bool mine, String? status, bool incrementUnread = false}) {
    final items = List<Chat>.from(state.items);
    final i = items.indexWhere((c) => c.id == chatId);
    if (i == -1) {
      unawaited(fetchChatsList(refresh: true));
      return;
    }
    final old = items.removeAt(i);
    final row = old.copyWith(
      lastMessage: text,
      lastMessageTime: DateTime.now(),
      lastMessageIsMine: mine,
      lastMessageStatus: status,
      unreadCount: incrementUnread ? old.unreadCount + 1 : null,
    );
    items.insert(0, row);
    emit(state.copyWith(items: items));
  }

  // ---------------------------------------------------------------- events

  void _setupSocketListeners() {
    if (_listening) return;
    _listening = true;
    WidgetsBinding.instance.addObserver(this);
    socketRepo.onAnyEvent((eventName, data) {
      if (data is! Map) return;
      final map = Map<String, dynamic>.from(data);
      switch (eventName) {
        case 'chatStarted':
          _handleChatStarted(map);
          break;
        case 'newMessage':
          _handleNewMessage(map);
          break;
        case 'typing':
          _handleTyping(map);
          break;
        case 'message:read':
          _handleRead(map);
          break;
        case 'user:updated':
          _handleUserUpdated(map);
          break;
      }
    });
    // On every (re)connect, after the repo re-joined the open chat:
    // replay → outbox → list.
    socketRepo.onConnected(() async {
      final open = _openChatId;
      if (open != null) await _replay(open);
      await flush();
      unawaited(refreshListAndUnread());
    });
    // 38a: the chat answers its own joinChat refusals.
    _releaseJoinErrors =
        SocketService.instance.claimErrors(const ['joinChat']);
    _joinErrors =
        SocketService.instance.errorsFor('joinChat').listen(_onJoinError);
  }

  /// `joinChat` refused. `not_found`: the receiver doesn't exist and there
  /// is no chat with them (an existing chat still opens): drop what waits
  /// for them in the outbox. `validation` (no receiver, or yourself): an
  /// app bug, nothing to tell the user.
  Future<void> _onJoinError(SocketError error) async {
    final peer = socketRepo.openPeerId;
    _log('joinChat refused for $peer: ${error.code} ${error.message ?? ''}');
    if (error.code == SocketErrorCode.validation) return;
    if (error.code == SocketErrorCode.notFound && peer != null) {
      await _outbox.removeForReceiver(peer);
    }
    if (!_openChatErrors.isClosed) _openChatErrors.add(error.code);
  }

  /// What the screen was opened with (profile, push), for when the server
  /// can't look the peer up and sends a null name / image.
  String? _openPeerName;
  String? _openPeerImage;

  void _handleChatStarted(Map<String, dynamic> data) {
    var chat = Chat.fromChatStarted(data);
    if (chat.receiver.name.isEmpty || chat.receiver.image.isEmpty) {
      chat = chat.copyWith(
        receiver: ChatUser(
          id: chat.receiver.id,
          name: chat.receiver.name.isEmpty
              ? (_openPeerName ?? '')
              : chat.receiver.name,
          image: chat.receiver.image.isEmpty
              ? (_openPeerImage ?? '')
              : chat.receiver.image,
          username: chat.receiver.username,
          accountRole: chat.receiver.accountRole,
        ),
      );
    }
    if (socketRepo.openPeerId != chat.receiverId) return;
    final known = _openChatId == chat.id;
    _openChatId = chat.id;
    // Keep list info (unread, last message) if we have the row.
    final row = state.items.where((c) => c.id == chat.id);
    emit(state.copyWith(
        openChat: row.isEmpty ? chat : row.first.copyWith(receiver: chat.receiver),
        startChatStatus: Status.loaded));
    if (!known) unawaited(_loadOpenChat(chat.id));
  }

  void _handleNewMessage(Map<String, dynamic> data) {
    final message = Message.fromJson(data);
    _upsert(message);
    final mine = _isMine(message);
    if (!mine) _clearTyping(message.chatId);
    final isOpen = message.chatId == _openChatId;
    _touchChatRow(message.chatId, message.message,
        mine: mine,
        status: mine ? 'sent' : null,
        incrementUnread: !mine && !isOpen);
    if (isOpen && !mine) _scheduleRead();
  }

  /// 39a: `user:updated { id, name, username, image }`, from a peer or
  /// ourselves. Every copy of that person shows the new name and picture
  /// at once: the chat list, the open chat and its bubbles.
  void _handleUserUpdated(Map<String, dynamic> data) {
    final id = data['id']?.toString();
    if (id == null) return;
    ChatUser patch(ChatUser u) =>
        u.id.toString() == id ? u.withProfile(data) : u;
    Chat patchChat(Chat c) =>
        c.copyWith(sender: patch(c.sender), receiver: patch(c.receiver));

    final open = state.openChat;
    final messages = state.messages.map((chatId, list) => MapEntry(
        chatId,
        list
            .map((m) =>
                m.copyWith(sender: patch(m.sender), receiver: patch(m.receiver)))
            .toList()));
    emit(state.copyWith(
      items: state.items.map(patchChat).toList(),
      openChat: open == null ? null : patchChat(open),
      messages: messages,
    ));
    if (_openPeerName != null && open?.receiverId == id) {
      _openPeerName = data['name']?.toString() ?? _openPeerName;
      _openPeerImage = data['image']?.toString() ?? '';
    }
  }

  void _handleTyping(Map<String, dynamic> data) {
    final chatId = data['chatId']?.toString();
    if (chatId == null) return;
    if (data['typing'] == true) {
      emit(state.copyWith(typing: {...state.typing, chatId: true}));
      _typingTimers[chatId]?.cancel();
      // Hide by ourselves too if the stop never comes.
      _typingTimers[chatId] =
          Timer(const Duration(seconds: 8), () => _clearTyping(chatId));
    } else {
      _clearTyping(chatId);
    }
  }

  void _clearTyping(String chatId) {
    _typingTimers.remove(chatId)?.cancel();
    if (state.typing[chatId] != true) return;
    emit(state.copyWith(
        typing: Map<String, bool>.from(state.typing)..remove(chatId)));
  }

  void _handleRead(Map<String, dynamic> data) {
    final chatId = data['chatId']?.toString();
    final upTo = data['upToMessageId']?.toString();
    if (chatId == null || upTo == null) return;
    if (data['readerId']?.toString() == _me.id.toString()) {
      // My own read (this or another device): clear the badge.
      final items = state.items
          .map((c) => c.id == chatId ? c.copyWith(unreadCount: 0) : c)
          .toList();
      emit(state.copyWith(items: items));
      unawaited(refreshUnreadCount());
      return;
    }
    final readAt = DateTime.tryParse(data['readAt']?.toString() ?? '');
    final list = (state.messages[chatId] ?? [])
        .map((m) => _isMine(m) && m.id.isNotEmpty && m.id.compareTo(upTo) <= 0
            ? m.copyWith(status: MessageStatus.read, readAt: readAt)
            : m)
        .toList();
    final items = state.items
        .map((c) => c.id == chatId && c.lastMessageIsMine
            ? c.copyWith(lastMessageStatus: 'read')
            : c)
        .toList();
    emit(state.copyWith(messages: {...state.messages, chatId: list}, items: items));
  }

  // ---------------------------------------------------------------- read

  /// While the chat is on screen and the app in the foreground: tell the
  /// server we read up to the newest incoming message (debounced).
  void _scheduleRead() {
    final chatId = _openChatId;
    if (chatId == null || !_foreground) return;
    _readTimer?.cancel();
    _readTimer = Timer(const Duration(milliseconds: 800), () async {
      final incoming = (state.messages[chatId] ?? [])
          .where((m) => !_isMine(m) && m.id.isNotEmpty);
      if (incoming.isEmpty) return;
      final newest = incoming.first.id; // list is newest first
      final key = '$chatId:$newest';
      if (key == _lastReadSent) return;
      try {
        await socketRepo.markRead(chatId, newest);
        _lastReadSent = key;
      } on AckError catch (e) {
        _log('message:read failed: $e'); // retried on the next message
      }
    });
  }

  // ---------------------------------------------------------------- typing

  void typingStart() {
    final id = _openChatId;
    if (id != null) socketRepo.typingStart(id);
  }

  void typingStop() {
    final id = _openChatId;
    if (id != null) socketRepo.typingStop(id);
  }

  // ---------------------------------------------------------------- app

  /// Paused: leave the chat room so pushes for it resume (a suspended
  /// socket would otherwise swallow them). Resumed: back in, catch up.
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.paused) {
      _foreground = false;
      socketRepo.leaveChat(forget: false);
    } else if (lifecycle == AppLifecycleState.resumed) {
      _foreground = true;
      if (!socketRepo.isConnected) return; // the connect hook catches up
      socketRepo.rejoinOpenChat();
      final open = _openChatId;
      if (open != null) unawaited(_replay(open));
      unawaited(flush());
      unawaited(refreshListAndUnread());
    }
  }

  /// Logout: forget everything of this account.
  Future<void> clearSession() async {
    closeChat();
    _cursors.clear();
    _oldest.clear();
    await _outbox.clear();
    emit(const ChatState());
  }

  @override
  Future<void> close() {
    log('👋 Closing chat cubit and resources');
    WidgetsBinding.instance.removeObserver(this);
    _joinErrors?.cancel();
    _releaseJoinErrors?.call();
    _openChatErrors.close();
    _flushRetry?.cancel();
    _readTimer?.cancel();
    for (final t in _typingTimers.values) {
      t.cancel();
    }
    socketRepo.dispose();
    return super.close();
  }
}
