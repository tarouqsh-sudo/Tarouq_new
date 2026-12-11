import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'package:tarouq/app/features/group/models/comment_model.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/services/socket_service.dart';

import 'package:tarouq/core/utils/app_enums.dart';

/// Duel events on the app's one socket ([SocketService]).
class GroupSocketRepo {
  GroupSocketRepo() {
    // Rooms don't survive a reconnect: subscribe again every time.
    _service.onConnected(() {
      final member = _currentMember;
      if (member != null) _emitSubscribe(member);
    });
  }

  final SocketService _service = SocketService.instance;
  GroupMember? _currentMember;
  Function(String, dynamic)? _anyEventCallback;
  VoidCallback? _removeAnyListener;

  /// Called on every `group:subscribe` this socket sends: the first one, a
  /// resubscribe and the one after a reconnect.
  VoidCallback? onSubscribe;

  /// Events that belong to other features on the shared socket.
  static const _notDuelEvents = {
    'chatStarted',
    'newMessage',
    'typing',
    'message:read',
    // Handled by SocketService (session) and the per-event error streams.
    'error:handle',
  };

  bool get isConnected => _service.isConnected;

  /// Makes sure the shared socket is up (no-op when it already is).
  Future<void> connect() => _service.start();

  void onAnyEvent(Function(String, dynamic) callback) {
    _anyEventCallback = callback;
    _removeAnyListener ??= _service.onAny((event, data) {
      if (_notDuelEvents.contains(event) ||
          event.startsWith('presence:') ||
          event.startsWith('pool:')) {
        return;
      }
      log('📩 Received Event Name: $event');
      log('📦 Event Data: $data');
      _anyEventCallback?.call(event, data);
    });
  }

  void groupSubscribe(GroupMember member) {
    if (_currentMember?.groupId != member.groupId) {
      groupUnsubscribe();
    }
    _currentMember = member;
    if (_service.isConnected) {
      _emitSubscribe(member);
    } else {
      // The connect hook subscribes once the socket is up.
      _service.start();
    }
  }

  /// `{ groupId, role }` only: the server takes the user from the token and
  /// checks the role with Laravel (`poet` needs an accepted invitation,
  /// `manager` owner/manager rights). It always answers with `group:state`.
  void _emitSubscribe(GroupMember member) {
    final payload = {'groupId': member.groupId, 'role': member.role ?? 'user'};
    onSubscribe?.call();
    emit('group:subscribe', payload);
    debugPrint('📤 group:subscribe $payload');
  }

  /// Subscribes again with the same role (app resume): the server answers
  /// with a fresh `group:state`. A poet who dropped off comes back from
  /// "away" this way.
  void resubscribe({String? role}) {
    final member = _currentMember;
    if (member == null) return;
    if (role != null) {
      _currentMember = GroupMember(
          id: member.id, groupId: member.groupId, role: role);
    }
    if (_service.isConnected) {
      _emitSubscribe(_currentMember!);
    } else {
      _service.start();
    }
  }

  /// The role this socket subscribed with (`poet`, `manager`, `user`).
  String? get subscribedRole => _currentMember?.role;

  void groupUnsubscribe({bool? groupLeave}) {
    if (_currentMember != null) {
      emit('group:unsubscribe', {"leaveGroup": groupLeave ?? false});
      debugPrint('📤 group:unsubscribe group ${_currentMember?.groupId}');
      _currentMember = null;
    }
  }

  bool emit(String event, dynamic data) => _service.emit(event, data);

  /// The flash's own fields are relayed as they are; the server adds the
  /// sender (`user`).
  ///
  /// 47a: completes with `{ ok, commentId }`; a refusal throws [AckError]
  /// (flashes_disabled, rate_limited, validation, timeout, offline).
  Future<Map<String, dynamic>> sendFlash(
      {required Flash flash, required int groupId}) {
    log('📤 Sending flash: ${flash.name} ${flash.filePath} to group: $groupId');
    return _service.emitAck('send:flash', {
      'groupId': groupId,
      'id': flash.id,
      'name': flash.name,
      'file_path': flash.filePath,
    });
  }

  /// `{ groupId, comment }` only: the author is the token owner.
  bool sendComment({required int groupId, required String comment}) {
    log("sending comment to $groupId");
    return emit('send:comment', {'groupId': groupId, 'comment': comment});
  }

  /// 42a: a host skips the rest of the active poet's turn. [turnIndex] (the
  /// turn we see) makes a late skip `stale` instead of skipping the next
  /// poet. Completes with the ack; a refusal throws an AckError
  /// (`forbidden` for a non-host, `conflict` when the duel isn't running).
  Future<Map<String, dynamic>> skipTurn(
      {required int groupId, int? turnIndex}) {
    log('📤 turn:skip group=$groupId turnIndex=$turnIndex');
    return _service.emitAck('turn:skip', {
      'groupId': groupId,
      if (turnIndex != null) 'turnIndex': turnIndex,
    });
  }

  /// 40a: the host closes (false) or reopens (true) the duel's comments.
  /// Completes with the ack `{ ok, enabled }`; a refusal (forbidden for
  /// anyone but the host) throws an AckError.
  /// 47a: a host turns flash voices off (false) or on (true).
  Future<Map<String, dynamic>> setFlashes(
      {required int groupId, required bool enabled}) {
    log('📤 group:flashes enabled=$enabled group=$groupId');
    return _service.emitAck(
        'group:flashes', {'groupId': groupId, 'enabled': enabled});
  }

  Future<Map<String, dynamic>> setComments(
      {required int groupId, required bool enabled}) {
    log('📤 group:comments enabled=$enabled group=$groupId');
    return _service.emitAck(
        'group:comments', {'groupId': groupId, 'enabled': enabled});
  }

  /// A mawal: any accepted poet, any time; never changes the turn.
  void sendMawal({required int groupId, required String audioId}) {
    emit('send:mawal', {'groupId': groupId, 'audioId': audioId});
    log('📤 send:mawal audioId=$audioId group=$groupId');
  }

  /// A verse on your turn. [turnIndex] is the current verse counter: a send
  /// into a turn that already moved is refused with `stale`.
  void sendAudio({
    required int groupId,
    required String audioId,
    required int? durationMs,
    required int? turnIndex,
  }) {
    emit('send:audio', {
      'groupId': groupId,
      'audioId': audioId,
      if (durationMs != null) 'durationMs': durationMs,
      if (turnIndex != null) 'turnIndex': turnIndex,
    });
    log('📤 send:audio audioId=$audioId turnIndex=$turnIndex group=$groupId');
  }

  /// 32a: what the active poet's mic is doing (`recording`, `uploading` or
  /// `cancelled`), shown on their seat to the room. Completes with the ack
  /// `{ ok, turnIndex }` (42a: no deadline in it any more); a refusal
  /// throws an AckError.
  Future<Map<String, dynamic>> sendTurnRecording(
      {required int groupId, required String recordingState}) {
    log('📤 turn:recording $recordingState group=$groupId');
    return _service.emitAck(
        'turn:recording', {'groupId': groupId, 'state': recordingState});
  }

  void sendGroupStatus(int groupId, String status, {List<GroupMember>? poets}) {
    if (!isConnected) return;

    final Map<String, dynamic> payload = {'groupId': groupId, 'status': status};
    List<Map<String, dynamic>> poetsList = [];
    // If poets list is provided and status is 'started', include the poets order
    if (poets != null && status == 'started') {
      // Format the poets list as poetIncomeRanking with poetId and income
      poetsList = List<Map<String, dynamic>>.generate(
        poets.length,
        (index) => {
          'poetId': poets[index].id.toString(),
          'income': index,
        },
      );

      payload['poetIncomeRanking'] = poetsList;
    }

    emit('group:status', payload);
    log('📤 Sending group status: $status for group: $groupId${poets != null ? " with reordered poets $poetsList" : ""}');
  }

  void updateGroupTheme(int groupId, ThemeDetail theme) {
    if (!isConnected) {
      log('❌ Cannot update group theme: Socket not connected');
      return;
    }
    try {
      emit('group:update', {'groupId': groupId, 'theme': theme.toJson()});
      log('📤 Sending group theme update:');
      log('  - Group ID: $groupId');
      log('  - Theme: ${theme.activeBackground!.id}');
    } catch (e) {
      log('❌ Error updating group theme: $e');
    }
  }

  void removeMember(int groupId, int poetId, InvitedUserRole role) {
    if (!isConnected) return;
    String event = role == InvitedUserRole.manager
        ? 'group:remove-manager'
        : 'group:remove-poet';
    emit(event, {'groupId': groupId, 'userId': poetId.toString()});
    log('📤triggeredEvent: $event data: "groupId" : $groupId , "userId" : $poetId');
  }

  void deleteGroup(int groupId) {
    if (!isConnected) {
      log('❌ Cannot delete group: Socket not connected');
      return;
    }
    try {
      emit('group:delete', {'groupId': groupId});
      log('📤 Sending group delete request:');
      log('  - Group ID: $groupId');
    } catch (e) {
      log('❌ Error deleting group: $e');
    }
  }

  /// Leaves the current duel. The shared socket stays connected.
  void dispose() {
    log('📤 GroupSocketRepo dispose called');
    groupUnsubscribe();
    _currentMember = null;
    _anyEventCallback = null;
  }

  void sendRepeat(int groupId) {
    if (!isConnected) {
      log('❌ Cannot send repeat: Socket not connected');
      return;
    }
    try {
      emit('send:repeat', {'groupId': groupId});
      log('📤 Sending repeat event for group $groupId');
    } catch (e) {
      log('❌ Error sending repeat: $e');
    }
  }

  void sendCustomSpeedAudio(int groupId,
      {double? applauseSpeed, double? audienceSpeed}) {
    if (!isConnected) {
      log('❌ Cannot send custom speed audio: Socket not connected');
      return;
    }
    try {
      // Numbers, not strings; a speed that isn't sent stays as it is.
      emit('send:customSpeedAudio', {
        'groupId': groupId,
        if (applauseSpeed != null)
          'applauseSpeed': double.parse(applauseSpeed.toStringAsFixed(2)),
        if (audienceSpeed != null)
          'audienceSpeed': double.parse(audienceSpeed.toStringAsFixed(2)),
      });
      log('📤 Sending custom speed audio:');
      log('  - Group ID: $groupId');
      log('  - Applause Speed: ${double.tryParse(applauseSpeed?.toStringAsFixed(2) ?? '1.0')}');
      log('  - Audience Speed: ${double.tryParse(audienceSpeed?.toStringAsFixed(2) ?? '1.0')}');
    } catch (e) {
      log('❌ Error sending custom speed audio: $e');
    }
  }

}
