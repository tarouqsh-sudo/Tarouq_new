import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:tarouq/core/api/errors/account_block.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/database/secure/secure_storage.dart';
import 'package:tarouq/core/services/socket_errors.dart';
import 'package:tarouq/core/utils/app_constants.dart';

export 'package:tarouq/core/services/socket_errors.dart';

/// Connection state of the app's one socket.
enum SocketStatus {
  /// Not started (logged out) or stopped.
  idle,
  connecting,
  connected,

  /// Dropped; the client library (or our backoff) is reconnecting.
  disconnected,

  /// Another device / socket of this user took over. We stay disconnected
  /// until the user chooses "use here" ([SocketService.useHere]).
  replaced,
}

/// Why the session ended. The app logs the user out on [unauthorized], and
/// on [accountBlocked] (41a: an admin blocked the account; see
/// [SocketService.blockReason]).
enum SocketSessionEnd { unauthorized, replaced, accountBlocked }

/// The one authenticated socket of the app (Node realtime server).
///
/// Chat, duels, presence, comments and the pool all go through it. The
/// server allows a single socket per user: a second one disconnects the
/// first with `replaced`, so there must never be two instances.
///
/// * Handshake: `auth: { token }` only. Identity is the token owner.
/// * Listeners registered with [on] survive reconnects and socket
///   recreation (token change): they are attached to whatever socket is
///   current.
/// * [onConnected] hooks run on every (re)connect: rooms don't survive a
///   reconnect, so features re-subscribe there.
class SocketService with WidgetsBindingObserver {
  SocketService._();
  static final SocketService instance = SocketService._();

  static const List<int> _backoffSeconds = [1, 2, 5, 10, 30];

  IO.Socket? _socket;
  String? _token;
  Timer? _retry;
  int _attempt = 0;
  bool _observing = false;

  final Map<String, List<void Function(dynamic)>> _handlers = {};
  final List<void Function(String, dynamic)> _anyHandlers = [];
  final List<void Function()> _connectHooks = [];
  final StreamController<SocketStatus> _statusController =
      StreamController<SocketStatus>.broadcast();
  final StreamController<SocketSessionEnd> _sessionEndController =
      StreamController<SocketSessionEnd>.broadcast();
  final StreamController<SocketError> _errorController =
      StreamController<SocketError>.broadcast();
  final Map<String, int> _errorClaims = {};

  SocketStatus _status = SocketStatus.idle;
  SocketStatus get status => _status;
  Stream<SocketStatus> get statusStream => _statusController.stream;

  /// `unauthorized` → log out; `replaced` → "logged in on another device";
  /// `accountBlocked` → log out and say the account is blocked.
  Stream<SocketSessionEnd> get sessionEnded => _sessionEndController.stream;

  /// Why an admin blocked the account (41a), when the server gave a reason.
  /// Set before [sessionEnded] says `accountBlocked`.
  String? get blockReason => _blockReason;
  String? _blockReason;

  bool get isConnected => _socket?.connected ?? false;

  /// Every feature-level `error:handle` (session errors are handled here).
  Stream<SocketError> get errors => _errorController.stream;

  /// `error:handle` for one client event, e.g. `send:audio`.
  Stream<SocketError> errorsFor(String event) =>
      _errorController.stream.where((e) => e.event == event);

  /// A feature that handles the errors of [events] itself claims them, so
  /// the app-wide fallback toast stays quiet for those. Returns a function
  /// that releases the claim.
  VoidCallback claimErrors(Iterable<String> events) {
    final list = events.toList();
    for (final e in list) {
      _errorClaims[e] = (_errorClaims[e] ?? 0) + 1;
    }
    return () {
      for (final e in list) {
        final n = (_errorClaims[e] ?? 1) - 1;
        if (n <= 0) {
          _errorClaims.remove(e);
        } else {
          _errorClaims[e] = n;
        }
      }
    };
  }

  bool isErrorClaimed(String event) => _errorClaims.containsKey(event);

  static void _log(String m) => debugPrint('🔌 [Socket] $m');

  /// Connects with the stored token. Safe to call repeatedly: does nothing
  /// when already connected with the same token.
  Future<void> start() async {
    final token = await SecureStorage().getAccessToken();
    if (token == null || token.isEmpty) {
      _log('start skipped: no token');
      return;
    }
    if (token == _token && _socket != null) {
      if (!isConnected && _status != SocketStatus.replaced) _socket!.connect();
      return;
    }
    _connect(token);
  }

  /// Logout / token removed: close the socket and forget the token.
  void stop() {
    _log('stopped');
    _token = null;
    _disposeSocket();
    _setStatus(SocketStatus.idle);
  }

  /// After `replaced`: take the session back on this device (the other
  /// device is disconnected in turn).
  void useHere() {
    final token = _token;
    if (token == null) return;
    _log('use here: reconnecting');
    _connect(token);
  }

  /// Listens to a server event. Returns a function that removes the
  /// listener.
  VoidCallback on(String event, void Function(dynamic data) handler) {
    (_handlers[event] ??= []).add(handler);
    return () => _handlers[event]?.remove(handler);
  }

  /// Listens to every server event (for features that dispatch on the event
  /// name themselves). Returns a function that removes the listener.
  VoidCallback onAny(void Function(String event, dynamic data) handler) {
    _anyHandlers.add(handler);
    return () => _anyHandlers.remove(handler);
  }

  /// Runs [hook] on every connect and reconnect (and right away if the
  /// socket is already connected). Returns a function that removes it.
  VoidCallback onConnected(void Function() hook) {
    _connectHooks.add(hook);
    if (isConnected) hook();
    return () => _connectHooks.remove(hook);
  }

  /// Emits only while connected: the library would otherwise buffer and
  /// replay it on reconnect, racing the features' own resubscribe logic.
  /// Returns false when nothing was sent.
  bool emit(String event, [dynamic data]) {
    final socket = _socket;
    if (socket == null || !socket.connected) {
      _log('emit $event dropped: not connected');
      return false;
    }
    socket.emit(event, data);
    return true;
  }

  /// Emits with an ack and waits for it. Completes with the ack map when it
  /// says `ok: true`; throws [AckError] for `ok: false`, a timeout (the
  /// socket dropped mid-flight) or when offline. A late ack after the
  /// timeout is ignored.
  Future<Map<String, dynamic>> emitAck(
    String event,
    Map<String, dynamic> payload, {
    Duration timeout = const Duration(seconds: 10),
  }) {
    final socket = _socket;
    if (socket == null || !socket.connected) {
      return Future.error(AckError(SocketErrorCode.offline));
    }
    final done = Completer<Map<String, dynamic>>();
    final timer = Timer(timeout, () {
      if (!done.isCompleted) {
        done.completeError(AckError(SocketErrorCode.timeout));
      }
    });
    socket.emitWithAck(event, payload, ack: (dynamic res) {
      timer.cancel();
      if (done.isCompleted) return;
      final raw = (res is List && res.isNotEmpty) ? res.first : res;
      if (raw is! Map) {
        done.completeError(AckError(SocketErrorCode.other, 'bad ack: $raw'));
        return;
      }
      final map = Map<String, dynamic>.from(raw);
      if (map['ok'] == true) {
        done.complete(map);
      } else {
        done.completeError(AckError(
          SocketErrorCode.parse(map['code']?.toString()),
          map['message']?.toString(),
        ));
      }
    });
    return done.future;
  }

  void _connect(String token) {
    _disposeSocket();
    _token = token;
    _attempt = 0;
    _ensureObserving();
    _log('connecting to ${Endpoints.socketUrl}');
    _setStatus(SocketStatus.connecting);

    final socket = IO.io(
      Endpoints.socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          // Nothing else: no userId, no fcm_token (ignored by the server).
          .setAuth({'token': token})
          // Never reuse a cached manager that still holds an old token.
          .enableForceNew()
          .enableReconnection()
          .disableAutoConnect()
          .build(),
    );

    socket.onConnect((_) {
      if (!identical(_socket, socket)) return;
      _attempt = 0;
      _retry?.cancel();
      _log('connected (${socket.id})');
      _setStatus(SocketStatus.connected);
      for (final hook in List.of(_connectHooks)) {
        try {
          hook();
        } catch (e) {
          _log('connect hook failed: $e');
        }
      }
    });

    socket.onDisconnect((reason) {
      if (!identical(_socket, socket)) return;
      _log('disconnected: $reason');
      if (_status != SocketStatus.replaced) {
        _setStatus(SocketStatus.disconnected);
      }
      // The server only disconnects us itself for `replaced` or
      // `unauthorized`, and the library won't reconnect after it. The
      // `error:handle` that says which one is sent right before the close
      // and the Dart client can lose it, so find out ourselves.
      if (reason == 'io server disconnect') {
        _resolveServerDisconnect(socket);
      }
    });

    socket.onConnectError((err) {
      if (!identical(_socket, socket)) return;
      final reason = _reason(err);
      _log('connect_error: $reason');
      if (reason == 'account_blocked') {
        // 41a: not a network error; don't try again.
        _blockReason = _blockReasonOf(err);
        _endSession(SocketSessionEnd.accountBlocked);
      } else if (reason == 'unauthorized') {
        _endSession(SocketSessionEnd.unauthorized);
      } else if (reason == 'auth_unavailable') {
        // A middleware rejection isn't retried by the library; back off
        // ourselves and keep the session.
        final wait =
            _backoffSeconds[_attempt.clamp(0, _backoffSeconds.length - 1)];
        _attempt++;
        _retry?.cancel();
        _retry = Timer(Duration(seconds: wait), () {
          if (identical(_socket, socket)) socket.connect();
        });
        _setStatus(SocketStatus.disconnected);
      } else {
        // Network problem: the library's reconnection handles it.
        _setStatus(SocketStatus.disconnected);
      }
    });

    socket.on('error:handle', (data) {
      if (!identical(_socket, socket)) return;
      final error = data is Map ? Map<String, dynamic>.from(data) : null;
      if (error == null) return;
      if (error['event'] != 'connection') {
        final parsed = SocketError.fromJson(error);
        _log('error: $parsed');
        _errorController.add(parsed);
        return;
      }
      _log('session error: ${error['code']} ${error['message']}');
      if (error['code'] == 'replaced') {
        _endSession(SocketSessionEnd.replaced);
      } else if (error['code'] == 'unauthorized') {
        _endSession(SocketSessionEnd.unauthorized);
      } else if (error['code'] == 'account_blocked') {
        // 41a: an open socket learns it on its next emit; the server then
        // disconnects it.
        _blockReason = AccountBlock.cleanReason(error['reason']);
        _endSession(SocketSessionEnd.accountBlocked);
      }
    });

    socket.onAny((event, data) {
      if (!identical(_socket, socket)) return;
      for (final handler in List.of(_handlers[event] ?? const [])) {
        try {
          handler(data);
        } catch (e, st) {
          _log('handler for $event failed: $e\n$st');
        }
      }
      for (final handler in List.of(_anyHandlers)) {
        try {
          handler(event, data);
        } catch (e, st) {
          _log('any-handler for $event failed: $e\n$st');
        }
      }
    });

    _socket = socket..connect();
  }

  /// A still-valid token means another socket of this user took over.
  Future<void> _resolveServerDisconnect(IO.Socket socket) async {
    final token = _token;
    if (token == null) return;
    int? status;
    try {
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 6),
        sendTimeout: const Duration(seconds: 6),
      ));
      final res = await dio
          .get(
            '${Endpoints.baseUrl}/profile',
            options: Options(
              headers: {
                'Authorization': 'Bearer $token',
                'Accept': 'application/json',
                'Accept-Language': AppConstants.serverLanguage,
                'X-Version': AppConstants.appVersion,
              },
              validateStatus: (_) => true,
            ),
          )
          .timeout(const Duration(seconds: 8));
      status = res.statusCode;
      _log('token check after server disconnect: $status');
      // 41a: a 403 that says the account is blocked, not just a bad token.
      final block = AccountBlock.fromBody(res.data);
      if (status == 403 && block != null && identical(_socket, socket)) {
        _blockReason = block.reason;
        _endSession(SocketSessionEnd.accountBlocked);
        return;
      }
    } catch (e) {
      _log('could not check the token after a server disconnect: $e');
    }
    // A session error that did arrive, or a newer socket, wins.
    if (!identical(_socket, socket)) return;
    if (status == 401 || status == 403) {
      _endSession(SocketSessionEnd.unauthorized);
    } else if (status != null && status < 500) {
      _endSession(SocketSessionEnd.replaced);
    } else {
      // Laravel unreachable: keep the session and try again later.
      _retry?.cancel();
      _retry = Timer(const Duration(seconds: 5), () {
        if (identical(_socket, socket)) socket.connect();
      });
    }
  }

  /// The reason in a `connect_error` (`data: { status_code, reason }`).
  static String? _blockReasonOf(dynamic err) {
    dynamic data;
    if (err is Map) {
      data = err['data'];
    } else {
      try {
        data = (err as dynamic).data;
      } catch (_) {}
    }
    return AccountBlock.cleanReason(data is Map ? data['reason'] : null);
  }

  void _endSession(SocketSessionEnd end) {
    _disposeSocket();
    if (end == SocketSessionEnd.replaced) {
      _setStatus(SocketStatus.replaced);
    } else {
      _token = null;
      _setStatus(SocketStatus.idle);
    }
    _sessionEndController.add(end);
  }

  void _disposeSocket() {
    _retry?.cancel();
    final socket = _socket;
    _socket = null;
    socket?.dispose(); // closes it and drops its listeners
  }

  void _setStatus(SocketStatus status) {
    if (_status == status) return;
    _status = status;
    _statusController.add(status);
  }

  void _ensureObserving() {
    if (_observing) return;
    _observing = true;
    WidgetsBinding.instance.addObserver(this);
  }

  /// iOS suspends the socket in the background. On resume reconnect if it
  /// dropped; the connect hooks then re-subscribe everything.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final socket = _socket;
    if (_token == null || socket == null) return;
    if (_status == SocketStatus.replaced) return;
    if (!socket.connected) {
      _log('resumed: reconnecting');
      socket.connect();
    }
  }

  static String? _reason(dynamic err) {
    if (err is Map) return err['message']?.toString();
    if (err is String) return err;
    try {
      return (err as dynamic).message?.toString();
    } catch (_) {
      return err?.toString();
    }
  }
}
