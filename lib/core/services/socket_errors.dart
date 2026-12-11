/// Error codes of the realtime server (`error:handle { event, code, message }`
/// and failed acks `{ ok: false, code, message }`). Decide what to do from
/// the code, never from the message text.
enum SocketErrorCode {
  /// Bad or missing payload field: an app bug. Don't retry the same payload.
  validation,

  /// Your role doesn't allow it / not your turn / not your chat.
  forbidden,

  /// The group or chat doesn't exist.
  notFound,

  /// The state doesn't allow it now (wrong poet count, duel not running).
  conflict,

  /// You acted on an old state (the turn already moved). Refresh, don't
  /// resend.
  stale,

  /// Laravel refused or is down; `message` is Laravel's text when there is
  /// one.
  upstream,

  /// Unexpected server error.
  server,

  /// Session level (`event: "connection"`), handled by SocketService.
  replaced,
  unauthorized,

  /// Chat ack only: unknown chat, not yours, or wrong receiver.
  notInChat,

  /// `send:comment` while the duel's host has closed the comments (40a).
  commentsDisabled,

  /// 47a: `send:flash` while a host has turned flashes off (hosts too).
  flashesDisabled,

  /// 47a: your last flash in this group was less than 3 s ago.
  rateLimited,

  /// 41a: a host blocked you from this group; every group action answers
  /// it. Don't retry.
  blockedFromGroup,

  /// 41a: an admin blocked the account (a session error, see SocketService).
  accountBlocked,

  /// Pool acks (see 10-pool).
  invalidSize,
  alreadyQueued,
  notPoet,
  notSubscribed,
  inDuel,

  /// Client side: no ack in time / not connected when emitting.
  timeout,
  offline,

  other;

  static SocketErrorCode parse(String? code) => switch (code) {
        'validation' => validation,
        'forbidden' => forbidden,
        'not_found' => notFound,
        'conflict' => conflict,
        'stale' => stale,
        'upstream' => upstream,
        'server' => server,
        'replaced' => replaced,
        'unauthorized' => unauthorized,
        'not_in_chat' => notInChat,
        'comments_disabled' => commentsDisabled,
        'flashes_disabled' => flashesDisabled,
        'rate_limited' => rateLimited,
        'blocked_from_group' => blockedFromGroup,
        'account_blocked' => accountBlocked,
        'invalid_size' => invalidSize,
        'already_queued' => alreadyQueued,
        'not_poet' => notPoet,
        'not_subscribed' => notSubscribed,
        'in_duel' => inDuel,
        _ => other,
      };

  /// Retrying the same payload is only safe for these.
  bool get isRetryable =>
      this == server || this == upstream || this == timeout || this == offline;
}

/// One `error:handle` from the server.
class SocketError {
  const SocketError({required this.event, required this.code, this.message});

  /// The client event that failed (`group:status`, `send:audio`, …).
  final String event;
  final SocketErrorCode code;

  /// Human text (Arabic or English). For logs or a fallback toast only.
  final String? message;

  factory SocketError.fromJson(Map<String, dynamic> json) => SocketError(
        event: json['event']?.toString() ?? '',
        code: SocketErrorCode.parse(json['code']?.toString()),
        message: json['message']?.toString(),
      );

  @override
  String toString() => 'SocketError($event, $code, $message)';
}

/// A failed ack (`{ ok: false, code, message }`), a timeout, or an emit
/// while offline.
class AckError implements Exception {
  AckError(this.code, [this.message]);

  final SocketErrorCode code;
  final String? message;

  @override
  String toString() => 'AckError($code, $message)';
}
