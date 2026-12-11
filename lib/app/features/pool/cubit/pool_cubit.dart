import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/pool/repo/pool_repo.dart';
import 'package:tarouq/core/services/socket_service.dart';

part 'pool_state.dart';

/// The matchmaking pool (integration guide 10): a poet joins a 2- or
/// 4-poet queue, gets matched, everyone accepts within 15 s, and Laravel
/// creates a public pool duel that starts by itself.
///
/// Listeners are app-wide: pool events arrive on any screen.
class PoolCubit extends Cubit<PoolState> {
  PoolCubit(this._repo) : super(const PoolState()) {
    _socket.on('pool:matched', _onMatched);
    _socket.on('pool:accepted', _onAccepted);
    _socket.on('pool:requeued', _onRequeued);
    _socket.on('pool:timeout', (_) => _onTimeout());
    _socket.on('pool:started', _onStarted);
    _socket.on('pool:error', _onError);
    _socket.onConnected(_resume);
  }

  final PoolRepo _repo;
  final SocketService _socket = SocketService.instance;

  static const Duration _acceptWindow = Duration(seconds: 15);
  static const Duration _waitWindow = Duration(seconds: 60);

  /// Requests in flight: their failures come back in the ack, so the
  /// mirrored `pool:error` is ignored meanwhile.
  int _pending = 0;
  bool _hadConnection = false;

  static void _log(String m) => debugPrint('🎯 [Pool] $m');

  static Map<String, dynamic> _map(dynamic d) =>
      d is Map ? Map<String, dynamic>.from(d) : const {};

  /// The user-facing text of a [PoolState.notice].
  static String? noticeText(String? notice) => switch (notice) {
        null => null,
        'timeout_wait' => 'لم نجد شاعراً متاحاً الآن، حاول مرة أخرى',
        'timeout_accept' => 'انتهى وقت قبول المطابقة',
        'declined' ||
        'timeout' ||
        'disconnected' =>
          'لم يكتمل القبول، عدت إلى مقدمة قائمة الانتظار',
        'start_failed' => 'تعذر إنشاء المحاورة، عدت إلى قائمة الانتظار',
        'match_lost' => 'انقطع الاتصال، أُلغيت المطابقة',
        'not_poet' => 'البحث عن محاورة متاح للشعراء فقط',
        'not_subscribed' => 'يلزم اشتراك شاعر فعّال للبحث عن محاورة',
        'in_duel' => 'غادر المحاورة الجارية أولاً',
        'start_invalid' => 'تعذر فتح المحاورة، حاول البحث مرة أخرى',
        'open_from_my_groups' =>
          'تم إنشاء المحاورة أثناء انقطاعك، افتحها من مجموعاتك',
        _ => 'تعذر الاتصال بالحوض، حاول مرة أخرى',
      };

  Future<Map<String, dynamic>> _ack(String event, Map<String, dynamic> data) async {
    _pending++;
    try {
      return await _socket.emitAck(event, data);
    } on AckError catch (e) {
      return {'ok': false, 'code': _codeName(e.code), 'message': e.message};
    } finally {
      _pending--;
    }
  }

  static String _codeName(SocketErrorCode c) => switch (c) {
        SocketErrorCode.invalidSize => 'invalid_size',
        SocketErrorCode.alreadyQueued => 'already_queued',
        SocketErrorCode.notPoet => 'not_poet',
        SocketErrorCode.notSubscribed => 'not_subscribed',
        SocketErrorCode.inDuel => 'in_duel',
        SocketErrorCode.validation => 'validation',
        SocketErrorCode.upstream => 'upstream',
        _ => 'server',
      };

  // ------------------------------------------------------------ requests

  Future<void> join(int size) async {
    if (state.isActive) return;
    _hadConnection = true;
    emit(PoolState(phase: PoolPhase.joining, size: size));
    final r = await _ack('pool:join', {'size': size});
    _log('join($size) ack: $r');
    if (r['ok'] == true) {
      // pool:matched may already have moved us on.
      if (state.phase == PoolPhase.joining) {
        emit(PoolState(
          phase: PoolPhase.searching,
          size: size,
          position: int.tryParse(r['position']?.toString() ?? ''),
          expiresAt: DateTime.tryParse(r['expiresAt']?.toString() ?? '')
                  ?.toLocal() ??
              DateTime.now().add(_waitWindow),
        ));
      }
    } else if (r['code'] == 'already_queued') {
      await _resync(size);
    } else {
      _log('join failed: ${r['code']} ${r['message']}');
      emit(PoolState(notice: r['code']?.toString()));
    }
  }

  Future<void> accept() async {
    if (state.phase != PoolPhase.matched || state.iAccepted) return;
    emit(state.copyWith(iAccepted: true)); // one tap only
    final r = await _ack('pool:accept', {'matchId': state.matchId});
    _log('accept ack: $r');
    if (r['ok'] != true && state.phase == PoolPhase.matched) {
      emit(const PoolState(notice: 'match_lost'));
    }
  }

  /// Out of the pool; the others go back to the front of the queue.
  Future<void> decline() async {
    final id = state.matchId;
    emit(const PoolState());
    if (id != null) _log('decline ack: ${await _ack('pool:decline', {'matchId': id})}');
  }

  Future<void> leave() async {
    emit(const PoolState());
    _log('leave ack: ${await _ack('pool:leave', {})}');
  }

  /// The UI showed [PoolState.groupId]'s duel.
  void startedHandled() => emit(const PoolState());

  void clearNotice() {
    if (state.notice != null) emit(state.copyWith());
  }

  // ------------------------------------------------------------ events

  void _onMatched(dynamic d) {
    final m = _map(d);
    final deadline =
        DateTime.tryParse(m['acceptDeadline']?.toString() ?? '')?.toLocal();
    final cap = DateTime.now().add(_acceptWindow); // guards clock skew
    _log('matched ${m['matchId']} deadline=${m['acceptDeadline']} now=${DateTime.now().toUtc().toIso8601String()} poets=${(m['poets'] as List?)?.length}');
    emit(PoolState(
      phase: PoolPhase.matched,
      size: int.tryParse(m['size']?.toString() ?? '') ?? state.size,
      matchId: m['matchId']?.toString(),
      poets: (m['poets'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      acceptDeadline:
          deadline == null || deadline.isAfter(cap) ? cap : deadline,
    ));
  }

  void _onAccepted(dynamic d) {
    final m = _map(d);
    _log('accepted $m');
    if (m['matchId'] != state.matchId) return;
    final ids =
        (m['acceptedIds'] as List? ?? []).map((e) => e.toString()).toList();
    emit(state.copyWith(
      acceptedIds: ids,
      phase: ids.length >= state.poets.length && state.poets.isNotEmpty
          ? PoolPhase.starting
          : state.phase,
    ));
  }

  void _onRequeued(dynamic d) {
    final m = _map(d);
    _log('requeued $m');
    emit(PoolState(
      phase: PoolPhase.searching,
      size: state.size,
      position: int.tryParse(m['position']?.toString() ?? ''),
      expiresAt: DateTime.now().add(_waitWindow), // the wait restarts
      notice: m['reason']?.toString(),
    ));
  }

  void _onTimeout() {
    _log('timeout (phase ${state.phase})');
    final wasMatched = state.phase == PoolPhase.matched;
    emit(PoolState(notice: wasMatched ? 'timeout_accept' : 'timeout_wait'));
  }

  void _onStarted(dynamic d) {
    final m = _map(d);
    final groupId = int.tryParse(m['groupId']?.toString() ?? '');
    _log('started $m');
    if (groupId == null || groupId <= 0) {
      // No usable duel id: don't open a missing group.
      emit(const PoolState(notice: 'start_invalid'));
      return;
    }
    emit(state.copyWith(
        phase: PoolPhase.started,
        groupId: groupId,
        hostId: m['hostId']?.toString()));
  }

  void _onError(dynamic d) {
    _log('pool:error $d (pending $_pending)');
    if (_pending > 0) return; // our own request: the ack handles it
    final m = _map(d);
    // Unsolicited: Laravel refused us when it created the duel.
    if (m['code'] == 'not_subscribed') {
      emit(const PoolState(notice: 'not_subscribed'));
    }
  }

  /// The server drops a queued socket on disconnect (no grace), and a drop
  /// while matched counts as a decline.
  Future<void> _resume() async {
    if (!_hadConnection) return;
    switch (state.phase) {
      case PoolPhase.searching:
      case PoolPhase.joining:
        final size = state.size;
        emit(const PoolState());
        if (size != null) await join(size);
        break;
      case PoolPhase.matched:
        emit(const PoolState(notice: 'match_lost'));
        break;
      case PoolPhase.starting:
        try {
          final s = await _repo.status();
          if (s['queued'] != true) {
            emit(const PoolState(notice: 'open_from_my_groups'));
          }
        } catch (e) {
          _log('status failed: $e');
        }
        break;
      default:
        break;
    }
  }

  /// `already_queued`: the old socket never dropped (fast reconnect,
  /// second device). Restore from the server's view.
  Future<void> _resync(int size) async {
    try {
      final s = await _repo.status();
      if (s['queued'] != true) {
        emit(const PoolState());
        await join(size);
        return;
      }
      emit(PoolState(
        phase: s['matchId'] == null ? PoolPhase.searching : PoolPhase.matched,
        size: int.tryParse(s['size']?.toString() ?? '') ?? size,
        position: int.tryParse(s['position']?.toString() ?? ''),
        matchId: s['matchId']?.toString(),
        expiresAt: DateTime.now().add(_waitWindow),
        acceptDeadline: DateTime.now().add(_acceptWindow),
      ));
    } catch (e) {
      _log('resync failed: $e');
      emit(const PoolState(notice: 'server'));
    }
  }
}
