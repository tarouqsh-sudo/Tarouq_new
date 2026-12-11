part of 'pool_cubit.dart';

enum PoolPhase { idle, joining, searching, matched, starting, started }

class PoolState extends Equatable {
  const PoolState({
    this.phase = PoolPhase.idle,
    this.size,
    this.position,
    this.expiresAt,
    this.matchId,
    this.poets = const [],
    this.acceptDeadline,
    this.acceptedIds = const [],
    this.iAccepted = false,
    this.groupId,
    this.hostId,
    this.notice,
  });

  final PoolPhase phase;

  /// 2 or 4 poets.
  final int? size;

  /// 1-based place in the queue while searching.
  final int? position;

  /// Searching countdown (60 s without a match → out of the pool).
  final DateTime? expiresAt;
  final String? matchId;

  /// The matched poets (server user blocks), in queue order.
  final List<Map<String, dynamic>> poets;

  /// Accept countdown (15 s), clamped against clock skew.
  final DateTime? acceptDeadline;
  final List<String> acceptedIds;
  final bool iAccepted;

  /// The pool duel Laravel created.
  final int? groupId;

  /// The pool duel's one host (40a): the first poet of the duel order.
  final String? hostId;

  /// A one-off message for the user (see [PoolCubit.noticeText]).
  final String? notice;

  bool get isActive =>
      phase != PoolPhase.idle && phase != PoolPhase.started;

  PoolState copyWith({
    PoolPhase? phase,
    int? size,
    int? position,
    DateTime? expiresAt,
    String? matchId,
    List<Map<String, dynamic>>? poets,
    DateTime? acceptDeadline,
    List<String>? acceptedIds,
    bool? iAccepted,
    int? groupId,
    String? hostId,
    String? notice,
  }) =>
      PoolState(
        phase: phase ?? this.phase,
        size: size ?? this.size,
        position: position ?? this.position,
        expiresAt: expiresAt ?? this.expiresAt,
        matchId: matchId ?? this.matchId,
        poets: poets ?? this.poets,
        acceptDeadline: acceptDeadline ?? this.acceptDeadline,
        acceptedIds: acceptedIds ?? this.acceptedIds,
        iAccepted: iAccepted ?? this.iAccepted,
        groupId: groupId ?? this.groupId,
        hostId: hostId ?? this.hostId,
        notice: notice,
      );

  @override
  List<Object?> get props => [
        phase,
        size,
        position,
        expiresAt,
        matchId,
        poets,
        acceptDeadline,
        acceptedIds,
        iAccepted,
        groupId,
        hostId,
        notice,
      ];
}
