import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:tarouq/core/services/socket_service.dart';

/// Who is online (integration guide 07), shared by every screen.
///
/// Screens don't subscribe themselves: a [watch] / [unwatch] pair per
/// widget showing a person (see `PresenceDot`). Ids are reference counted
/// and batched into `presence:subscribe` / `presence:unsubscribe` calls of
/// at most 200 ids. Watch lists live on the socket, so everything watched
/// is subscribed again after every reconnect (the ack is the resync).
class PresenceService {
  PresenceService._();
  static final PresenceService instance = PresenceService._();

  static const int _maxPerCall = 200;

  final SocketService _socket = SocketService.instance;
  final Map<String, bool> _online = {};

  /// When each user was last online (local time): null while online, and
  /// for a user not seen going offline since presence was deployed.
  final Map<String, DateTime?> _lastSeen = {};
  final Map<String, int> _refs = {};
  final Set<String> _toSubscribe = {};
  final Set<String> _toUnsubscribe = {};
  final StreamController<String> _changes = StreamController.broadcast();
  Timer? _batch;
  bool _started = false;

  /// Ids whose state changed.
  Stream<String> get changes => _changes.stream;

  /// Null until the server or a REST payload told us.
  bool? isOnline(String userId) => _online[userId];

  /// When [userId] was last online (local time); null while online or not
  /// known (chat-last-seen: then show nothing).
  DateTime? lastSeenAt(String userId) => _lastSeen[userId];

  static void _log(String m) => debugPrint('🟢 [Presence] $m');

  void _start() {
    if (_started) return;
    _started = true;
    _socket.on('presence:update', (data) {
      if (data is Map) _apply(Map<String, dynamic>.from(data));
    });
    _socket.onConnected(() {
      if (_refs.isEmpty) return;
      _toUnsubscribe.clear();
      _subscribe(_refs.keys.toList());
    });
  }

  /// First paint from REST (`is_online` / `last_seen_at`, chat list
  /// `peer.isOnline` / `peer.lastSeenAt`); the socket corrects it once
  /// subscribed.
  void seed(String userId, bool? online, {DateTime? lastSeenAt}) {
    if (online == null || _online.containsKey(userId)) return;
    _set(userId, online, online ? null : lastSeenAt?.toLocal());
  }

  void watch(String userId) {
    if (userId.isEmpty || int.tryParse(userId) == null) return;
    _start();
    final n = (_refs[userId] ?? 0) + 1;
    _refs[userId] = n;
    if (n == 1) {
      _toUnsubscribe.remove(userId);
      _toSubscribe.add(userId);
      _scheduleBatch();
    }
  }

  void unwatch(String userId) {
    final n = (_refs[userId] ?? 0) - 1;
    if (n > 0) {
      _refs[userId] = n;
      return;
    }
    _refs.remove(userId);
    _toSubscribe.remove(userId);
    _toUnsubscribe.add(userId);
    _scheduleBatch();
  }

  void _scheduleBatch() {
    _batch?.cancel();
    _batch = Timer(const Duration(milliseconds: 300), () {
      final sub = _toSubscribe.toList();
      final unsub = _toUnsubscribe.toList();
      _toSubscribe.clear();
      _toUnsubscribe.clear();
      // Unsubscribe first so the socket stays under its 200-id limit.
      if (unsub.isNotEmpty) _unsubscribe(unsub);
      if (sub.isNotEmpty) _subscribe(sub);
    });
  }

  Future<void> _subscribe(List<String> ids) async {
    if (!_socket.isConnected) return; // the connect hook subscribes
    for (var i = 0; i < ids.length; i += _maxPerCall) {
      final chunk = ids.sublist(i, (i + _maxPerCall).clamp(0, ids.length));
      try {
        final ack =
            await _socket.emitAck('presence:subscribe', {'userIds': chunk});
        for (final u in (ack['users'] as List? ?? [])) {
          if (u is Map) _apply(Map<String, dynamic>.from(u));
        }
      } on AckError catch (e) {
        _log('subscribe failed: $e');
      }
    }
  }

  Future<void> _unsubscribe(List<String> ids) async {
    if (!_socket.isConnected) return;
    for (var i = 0; i < ids.length; i += _maxPerCall) {
      final chunk = ids.sublist(i, (i + _maxPerCall).clamp(0, ids.length));
      try {
        await _socket.emitAck('presence:unsubscribe', {'userIds': chunk});
      } on AckError catch (e) {
        _log('unsubscribe failed: $e');
      }
    }
  }

  /// `{ userId, online, lastSeenAt }` (ack users, snapshot, update).
  /// `lastSeenAt` is UTC ISO 8601, null while online.
  void _apply(Map<String, dynamic> u) {
    final id = u['userId']?.toString();
    if (id == null) return;
    final online = u['online'] == true;
    final lastSeen =
        DateTime.tryParse(u['lastSeenAt']?.toString() ?? '')?.toLocal();
    _set(id, online, online ? null : lastSeen);
  }

  void _set(String userId, bool online, DateTime? lastSeenAt) {
    if (_online[userId] == online && _lastSeen[userId] == lastSeenAt) return;
    _online[userId] = online;
    _lastSeen[userId] = lastSeenAt;
    _changes.add(userId);
  }
}
