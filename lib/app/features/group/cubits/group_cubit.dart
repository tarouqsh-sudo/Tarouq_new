import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:tarouq/app/features/gifts/model/gift_event.dart';
import 'package:tarouq/app/features/group/models/group_block.dart';
import 'package:tarouq/app/features/group/models/comment_model.dart';
import 'package:tarouq/app/features/group/models/duel_intro.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/group/models/invite_suggestion.dart';
import 'package:tarouq/app/features/group/models/join_request.dart';
import 'package:tarouq/app/features/group/repo/group_repo.dart';
import 'package:tarouq/app/features/group/repo/group_socket_repo.dart';
import 'package:tarouq/app/features/group/utils/clap_track.dart';
import 'package:tarouq/app/features/group/utils/crowd_mix.dart';
import 'package:tarouq/core/services/socket_service.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/database/secure/secure_storage.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';
import '../../../../core/database/models/user_model.dart';
import '../models/dto/create_group_dto.dart';
import 'package:just_audio/just_audio.dart';

part 'group_state.dart';

class GroupCubit extends Cubit<GroupState> {
  final GroupRepo repo;
  final GroupSocketRepo socketRepo;
  final UserBox user;
  final SecureStorage secureStorage;
  late final PaginationHelper<Comment> _commentsPaginationHelper;
  late final StreamController<Flash> _flashStreamController;
  Stream<Flash> get flashStream => _flashStreamController.stream;

  /// Gifts sent in this duel's room (`receive:gift`, 46a), for the banner.
  final _giftStreamController = StreamController<GiftEvent>.broadcast();
  Stream<GiftEvent> get giftStream => _giftStreamController.stream;
  AudioRecorder audioRecorder = AudioRecorder();
  bool _isRecording = false;
  bool _isRecordingMawal = false;
  bool get isRecordingMawal => _isRecordingMawal;
  List<GroupMember>? _reorderedPoets;
  Timer? recordingTimer;

  AudioPlayer audioPlayer = AudioPlayer();
  AudioPlayer audienceAudioPlayer = AudioPlayer();
  ClapTrack clappingPlayer = ClapTrack();
  AudioPlayer mawalAudioPlayer = AudioPlayer();

  void sendCustomSpeedAudio({double? applauseSpeed, double? audienceSpeed}) {
    if (state.group == null) return;
    socketRepo.sendCustomSpeedAudio(
      state.group!.id,
      applauseSpeed: applauseSpeed,
      audienceSpeed: audienceSpeed,
    );
  }

  final _recordingStreamController =
      StreamController<RecordingState>.broadcast();
  Stream<RecordingState> get recordingStream =>
      _recordingStreamController.stream;
  GroupCubit(
      {required this.repo,
      required this.socketRepo,
      required this.user,
      required this.secureStorage})
      : _flashStreamController = StreamController<Flash>.broadcast(),
        super(GroupState()) {
    _commentsPaginationHelper = PaginationHelper<Comment>((int page,
            data) async =>
        await repo.fetchGroupComments(page: page, groupId: data['groupId']));
  }

  /// The group is updated in place by socket events; a state carrying the
  /// same group object would compare equal and not rebuild, so every such
  /// emit gets a new revision.
  @override
  void emit(GroupState state) {
    if (state.group != null && identical(state.group, this.state.group)) {
      state = state.copyWith(revision: this.state.revision + 1, e: state.e);
    }
    super.emit(state);
  }

  bool _isAudioPlaying = false;
  bool get isAudioPlaying => _isAudioPlaying;

  /// True until the first verse or موال of the duel arrives. At that point
  /// the opening poet may start with a موال or skip it (خلوها).
  bool _isOpeningTurn = true;
  bool get isOpeningTurn => _isOpeningTurn;
  int? get currentUserId => user.getUser()?.id;

  bool get isRecording => _isRecording;

  final _commentStreamController = StreamController<Comment>.broadcast();
  Stream<Comment> get commentStream => _commentStreamController.stream;

  /// 39a: `user:updated { id, name, username, image }` for someone in this
  /// duel, so the live comments on the stage can show the new name and
  /// picture too.
  final _profileUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get profileUpdates =>
      _profileUpdateController.stream;

  final _voiceStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get voiceStream => _voiceStreamController.stream;

  /// Whether a [voiceStream] message says whose turn it is. The crowd
  /// results, a rejoin's resume and stop-all have no `poetId`, and a mawal
  /// carries its singer (or null), not the turn: reading those as the turn
  /// hid خلوها and threw the next poet's recording away.
  static bool carriesTurn(Map<String, dynamic> data) =>
      data.containsKey('poetId') &&
      !data.containsKey('mawalUrl') &&
      !data.containsKey('localMawal') &&
      !data.containsKey('stopAudience');

  /// Ticks on every duel event and audio change. The group is updated in
  /// place, so an emit that only touches it is dropped as "no change":
  /// widgets that must follow presence, the turn or playback listen here.
  final duelTick = ValueNotifier<int>(0);

  /// The crowd after a verse on this phone, chant and claps: VoicePlayer
  /// sets it, the stage follows it.
  final crowdMix = CrowdMix();

  /// Poets asking to join, oldest first, for the hosts in the room (30a):
  /// the "قبول طلبات" button shows while it isn't empty.
  final joinRequests = ValueNotifier<List<JoinRequest>>(const []);

  /// How much of the stage's bottom a poet's mic bar covers (its height
  /// and its gap to the edge), measured by VoiceRecorder; 0 without one.
  /// The live comments end above it.
  final micBarSpace = ValueNotifier<double>(0);
  Object? _micBarOwner;

  /// A poet is typing a comment in their mic bar: the live comments rise
  /// with the keyboard, as they do for a viewer's field.
  final poetTyping = ValueNotifier<bool>(false);

  /// A host is setting the poets' order (from the ⋯ menu): the stage shows
  /// the poets to drag, with save and cancel.
  final poetReorderMode = ValueNotifier<bool>(false);

  /// Whether the duel's comments are open (40a): its host closes and
  /// reopens them for everyone. From `group:state` (open when missing) and
  /// `group:comments-updated`; the comments sheet follows it.
  final commentsEnabled = ValueNotifier<bool>(true);

  /// Whether flash voices may be sent (47a): a host turns them off and on
  /// for everyone, hosts included. From `group:state` (on when missing) and
  /// `group:flashes-updated`. Closed comments don't stop flashes.
  final flashesEnabled = ValueNotifier<bool>(true);

  /// Ticks each time this phone's mic opens (a verse or a موال): a flash
  /// voice still playing stops then, so the mic doesn't take it in.
  final micOpened = ValueNotifier<int>(0);

  /// The mic bar of [owner] (a VoiceRecorder) covers [space].
  void reportMicBar(Object owner, double space) {
    if (isClosed) return;
    _micBarOwner = owner;
    micBarSpace.value = space;
  }

  /// [owner]'s mic bar is gone. A newer bar's report is kept.
  void clearMicBar(Object owner) {
    if (isClosed || _micBarOwner != owner) return;
    _micBarOwner = null;
    micBarSpace.value = 0;
  }

  /// 30a: after every subscribe a host gets the open requests right after
  /// `group:state`. Until they come (a rejoin) the list may be out of date;
  /// when they don't (Laravel down) it's emptied rather than left stale.
  bool _awaitingJoinBacklog = false;
  Timer? _joinBacklogTimeout;
  static const _joinBacklogWait = Duration(seconds: 3);

  /// A duel that just started (by hand or a pool countdown): the poets in
  /// turn order, for the intro card.
  final _introController = StreamController<DuelIntro>.broadcast();
  Stream<DuelIntro> get introStream => _introController.stream;

  /// A new verse is on its way (receive:audio, with its audioId): the
  /// player fades the crowd out now, not after the خلوها cue (change 28).
  final _verseComingController = StreamController<String?>.broadcast();
  Stream<String?> get verseComing => _verseComingController.stream;

  void setAudioPlaying(bool isPlaying) {
    _isAudioPlaying = isPlaying;
    duelTick.value++;
    log("isPlaying from setAudioPlaying $isPlaying");
    emit(state.copyWith()); // Trigger rebuild
  }

  bool canRecordInCurrentTurn(int activePoetId) {
    if (state.group == null || state.group!.groupPoets == null) return false;

    if (currentUserId == null) return false;

    return activePoetId == currentUserId;
  }

  /// Returns true when the recorder actually started.
  Future<bool> startRecording({bool isMawal = false}) async {
    // `_isRecording` follows the recorder's state stream asynchronously and
    // can be stale, so ask the recorder itself before refusing.
    if (_isRecording) {
      final reallyRecording = await audioRecorder
          .isRecording()
          .timeout(const Duration(seconds: 2), onTimeout: () => false);
      if (reallyRecording) {
        log('startRecording ignored: already recording');
        return false;
      }
      _isRecording = false;
    }

    try {
      if (await audioRecorder
          .hasPermission()
          .timeout(const Duration(seconds: 30), onTimeout: () => false)) {
        _isRecordingMawal = isMawal; // Set the flag when starting recording
        // The mic opens now: a flash voice still playing stops first.
        micOpened.value++;
        final String path =
            '${(await getTemporaryDirectory()).path}/${isMawal ? 'mawal' : 'recording'}_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await audioRecorder
            .start(
              const RecordConfig(
                encoder: AudioEncoder.aacLc,
                bitRate: 128000,
                sampleRate: 44100,
              ),
              path: path,
            )
            .timeout(const Duration(seconds: 4));

        _recordingStartedAt = DateTime.now();
        _startTimer();
        return true;
      }
      log('startRecording: microphone permission not granted');
    } on TimeoutException {
      log('startRecording timed out');
    } catch (e) {
      log('Error starting recording: $e');
    }
    return false;
  }

  /// Stops the recorder WITHOUT sending, so the poet can preview the clip
  /// first (WhatsApp-style). Returns the recorded file, or null.
  Future<File?> stopRecordingForPreview() async {
    try {
      final path = await audioRecorder.stop();
      if (path == null) return null;
      final file = File(path);
      return await file.exists() ? file : null;
    } catch (e) {
      log('Error stopping recording for preview: $e');
      _isRecording = false;
      return null;
    }
  }

  /// Stops (if needed) and throws the recording away.
  Future<void> cancelRecording() async {
    _isRecordingMawal = false;
    try {
      final path = await audioRecorder.stop();
      if (path != null) await discardRecording(File(path));
    } catch (e) {
      log('Error cancelling recording: $e');
      _isRecording = false;
    }
  }

  Future<void> discardRecording(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (e) {
      log('Error deleting recording: $e');
    }
  }

  /// Sends a clip the poet already previewed.
  /// 32a: our own verse in our turn. Tells the server the mic is on
  /// (`recording`), sending (`uploading`) or thrown away (`cancelled`), so
  /// the room sees it on our seat (a `turn:changed` with reason
  /// `recording`). The turn has no deadline to hold any more (42a).
  Future<void> sendTurnRecording(String recordingState) async {
    final group = state.group;
    if (group == null || group.status != GroupStatus.started) return;
    if (currentUserId == null || state.activePoetId != currentUserId) return;
    try {
      final ack = await socketRepo.sendTurnRecording(
          groupId: group.id, recordingState: recordingState);
      log('turn:recording $recordingState: turnIndex=${ack['turnIndex']}');
    } on AckError catch (e) {
      // forbidden (not our turn any more), conflict (the duel isn't
      // running), stale (the turn moved meanwhile): the next turn:changed
      // is the truth. not_found: the group is gone.
      log('turn:recording $recordingState refused: ${e.code} ${e.message}');
      if (e.code == SocketErrorCode.notFound) {
        emit(state.copyWith(groupDeleteStatus: Status.loaded));
      }
    }
  }

  Future<void> sendRecordedClip(File file, {required bool isMawal}) async {
    _isRecordingMawal = false;
    if (currentUserId == null) return;
    if (isMawal) {
      await sendMawalMessage(file, currentUserId!);
    } else {
      await sendVoiceMessage(file, currentUserId!);
    }
  }

  DateTime? _recordingStartedAt;
  bool _mawalToggleInFlight = false;

  /// Set by the voice bar: true while it records or previews its own clip, so
  /// a موال can't start a second recording on top of it.
  bool Function()? isVoiceClipActive;

  static void _mawalLog(String m) => debugPrint('🎙️ [موال] $m');

  /// The موال button: first press records, second press stops and sends.
  ///
  /// Decides from the recorder's real state *before* acting. The old handler
  /// started recording and then checked `isRecording`, which flips
  /// asynchronously — so sometimes one press started *and* immediately sent
  /// an empty موال ("the recording doesn't start").
  Future<MawalToggleResult> toggleMawalRecording() async {
    if (_mawalToggleInFlight) {
      _mawalLog('ignored: previous press still in progress');
      return MawalToggleResult.busy;
    }
    _mawalToggleInFlight = true;
    try {
      final recording = await audioRecorder
          .isRecording()
          .timeout(const Duration(seconds: 2), onTimeout: () => false);

      if (recording) {
        final startedAt = _recordingStartedAt;
        if (startedAt != null &&
            DateTime.now().difference(startedAt) < const Duration(seconds: 1)) {
          _mawalLog('too short — discarded instead of sending');
          await cancelRecording();
          return MawalToggleResult.tooShort;
        }
        _mawalLog('stopping and sending');
        await stopRecording(isMawal: true);
        return MawalToggleResult.sent;
      }

      if (myMawalUsed) {
        _mawalLog('blocked: a موال was sent in this turn already');
        return MawalToggleResult.alreadyUsed;
      }
      if (isVoiceClipActive?.call() ?? false) {
        _mawalLog('blocked: a voice clip is being recorded/previewed');
        return MawalToggleResult.blockedByVoiceClip;
      }
      // 33 rule 6: the crowd fades out here only, for good for this verse.
      muteCrowdForRecording();
      final started = await startRecording(isMawal: true);
      _mawalLog(started ? 'recording started' : 'could not start recording');
      return started ? MawalToggleResult.started : MawalToggleResult.failed;
    } finally {
      _mawalToggleInFlight = false;
    }
  }

  Future<void> stopRecording({bool isMawal = false}) async {
    // Don't gate on `_isRecording`: it follows the recorder's state stream
    // asynchronously and can be stale. Stopping an idle recorder is harmless
    // (it returns null).
    try {
      final path =
          await audioRecorder.stop().timeout(const Duration(seconds: 4));
      _isRecordingMawal = false;
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          if (isMawal) {
            await sendMawalMessage(file, currentUserId!);
          } else {
            await sendVoiceMessage(file, currentUserId!);
          }
        }
      }
    } catch (e) {
      log('Error stopping recording: $e');
      _isRecording = false;
    }
  }

  void _startTimer() {
    Duration duration = Duration.zero;
    recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isRecording) {
        timer.cancel();
        return;
      }
      duration += const Duration(seconds: 1);
      _recordingStreamController.add(RecordingState(
        isRecording: true,
        duration: duration,
      ));
      // The server refuses mawals over 120 s: send what we have in time.
      if (_isRecordingMawal && duration >= const Duration(seconds: 118)) {
        timer.cancel();
        _mawalLog('reached the 120 s limit — sending');
        _noticeController.add('وصلت للحد الأقصى للموال، تم إرساله');
        stopRecording(isMawal: true);
      }
    });
  }

  GroupMember? getActivePoet(int activePoetId) {
    if (state.group?.groupPoets == null) return null;
    try {
      return state.group!.groupPoets!
          .firstWhere((poet) => poet.id == activePoetId);
    } catch (e) {
      return null;
    }
  }

  void logTurnInfo(int activePoetId) {
    if (state.group?.groupPoets == null) return;

    final activePoet = getActivePoet(activePoetId);
    log('🎤 Turn Info:');
    log('  - Active Poet ID: $activePoetId');
    if (activePoet != null) {
      log('  - Active Poet Name: ${activePoet.userName}');
    }
  }

  /// The verse I sent and haven't seen come back as receive:audio yet.
  String? _pendingAudioId;

  /// Uploads the verse over HTTP, then sends only its id with the turn we
  /// believe is current. Success is our own receive:audio; failures come
  /// back as error:handle for send:audio (see [_listenToAudioErrors]).
  Future<void> sendVoiceMessage(File audioFile, int activePoetIndex) async {
    final group = state.group;
    if (group == null) {
      log('❌ Cannot send voice: No active group');
      return;
    }
    if (!canRecordInCurrentTurn(activePoetIndex)) {
      log('❌ Not your turn to record');
      return;
    }
    final upload = await _uploadAudio(audioFile, kind: 'verse');
    if (upload == null) return;
    _pendingAudioId = upload['audioId']?.toString();
    _lastVerseSend = () => socketRepo.sendAudio(
          groupId: group.id,
          audioId: _pendingAudioId!,
          durationMs: int.tryParse(upload['durationMs']?.toString() ?? ''),
          turnIndex: _turnIndex,
        );
    _lastVerseSend!();
  }

  void Function()? _lastVerseSend;

  /// POST /api/groups/:id/audio. Null (with a message to the user) when the
  /// upload was refused or failed.
  Future<Map<String, dynamic>?> _uploadAudio(File file,
      {required String kind, bool retried = false}) async {
    try {
      return await repo.uploadDuelAudio(
          groupId: state.group!.id, file: file, kind: kind);
    } on CustomDioException catch (e) {
      final code = e.response?.statusCode;
      final serverText = e.backendError?.message;
      log('❌ audio upload failed ($code): $serverText');
      if ((code == 503 || code == 500) && !retried) {
        await Future.delayed(const Duration(seconds: 2));
        return _uploadAudio(file, kind: kind, retried: true);
      }
      _noticeController.add(switch (code) {
        403 => kind == 'verse'
            ? 'ليس دورك الآن، لم يتم إرسال التسجيل'
            : 'الموال متاح لشعراء المحاورة فقط',
        413 => 'التسجيل أكبر من الحد المسموح',
        415 => 'تعذر قراءة التسجيل، أعد التسجيل',
        422 => kind == 'verse'
            ? 'البيت أطول من ٦٠ ثانية'
            : 'الموال أطول من ١٢٠ ثانية',
        404 => 'المحاورة غير موجودة',
        _ => 'تعذر رفع التسجيل، حاول مرة أخرى',
      });
      return null;
    } catch (e) {
      log('❌ audio upload failed: $e');
      _noticeController.add('تعذر رفع التسجيل، حاول مرة أخرى');
      return null;
    }
  }

  /// error:handle for send:audio / send:mawal.
  void _listenToAudioErrors() {
    if (_audioErrorSub != null) return;
    _releaseAudioErrorClaims = SocketService.instance.claimErrors(const [
      'send:audio',
      'send:mawal',
      'send:comment',
      'send:customSpeedAudio',
    ]);
    _audioErrorSub = SocketService.instance.errors
        .where((e) =>
            e.event == 'send:audio' ||
            e.event == 'send:mawal' ||
            e.event == 'send:comment' ||
            e.event == 'send:customSpeedAudio')
        .listen((e) async {
      if (state.group == null) return;
      log('audio error: $e');
      if (e.code == SocketErrorCode.blockedFromGroup) {
        // 41a: the screen leaves and says why; no toast of our own.
        if (e.event == 'send:comment') {
          final pending = state.items.where((c) => c.isPending).toList();
          if (pending.isNotEmpty) {
            _dropPendingComment(pending.first.comment, failed: false);
          }
        }
        _onBlockedFromGroup();
        return;
      }
      if (e.event == 'send:customSpeedAudio') {
        // Not saved: undo the dialog's preview, keep the speeds everyone
        // else still hears.
        final group = state.group!;
        audienceAudioPlayer.setSpeed(group.audienceSpeed ?? 1.0);
        clappingPlayer.setSpeed(group.applauseSpeed ?? 1.0);
        _noticeController.add('تعذر حفظ السرعة، حاول مرة أخرى');
        return;
      }
      if (e.event == 'send:comment') {
        // The server didn't store it: drop the pending copy, say why.
        final pending = state.items.where((c) => c.isPending).toList();
        _onCommentRefused(
            pending.isEmpty ? null : pending.first.comment, e.code);
        return;
      }
      if (e.event == 'send:mawal') {
        _noticeController.add(e.code == SocketErrorCode.forbidden
            ? 'الموال متاح لشعراء المحاورة فقط'
            : 'تعذر إرسال الموال، حاول مرة أخرى');
        return;
      }
      switch (e.code) {
        case SocketErrorCode.stale:
          // The turn moved (skip, double tap, late resume). Never resend this
          // clip; take the real state.
          _pendingAudioId = null;
          _lastVerseSend = null;
          _noticeController.add('انتقل الدور، لم يتم إرسال التسجيل');
          await refreshDuelState();
          break;
        case SocketErrorCode.conflict:
          // Not running (stopped).
          _noticeController.add(e.message == 'No poet for the current turn'
              ? 'تعذر تحديد الشاعر الحالي، يرجى إعادة تشغيل المحاورة'
              : 'المحاورة ليست جارية الآن');
          break;
        case SocketErrorCode.forbidden:
          _pendingAudioId = null;
          _lastVerseSend = null;
          _noticeController.add('ليس دورك الآن');
          break;
        case SocketErrorCode.upstream:
          // Idempotent: a second success is impossible (it would be stale).
          final resend = _lastVerseSend;
          _lastVerseSend = null;
          if (resend != null) {
            resend();
          } else {
            _noticeController.add('تعذر إرسال البيت، حاول مرة أخرى');
          }
          break;
        default:
          _pendingAudioId = null;
          _noticeController.add('تعذر إرسال البيت، أعد التسجيل');
      }
    });
  }

  StreamSubscription<SocketError>? _audioErrorSub;
  VoidCallback? _releaseAudioErrorClaims;

  /// Replaces the local duel with the server's snapshot (after `stale`).
  Future<void> refreshDuelState() async {
    final group = state.group;
    if (group == null) return;
    try {
      final snapshot = await repo.getDuelState(groupId: group.id);
      if (snapshot != null && !isClosed && state.group?.id == group.id) {
        _applyDuelState(snapshot);
      }
    } catch (e) {
      log('could not refresh the duel state: $e');
      socketRepo.resubscribe();
    }
  }

  Future<void> fetchCountedComments() async {
    if (state.group == null) return;

    emit(state.copyWith(countedCommentsStatus: Status.loading));
    try {
      final result =
          await repo.fetchGroupComments(page: 1, groupId: state.group!.id);
      // _countedComments = result.data; // Store original counted comments

      // // Add comments to the comments list for display in the UI
      // for (var comment in result.data) {
      //   _commentStreamController.add(comment);
      // }

      emit(state.copyWith(
          countedComments: result.data, countedCommentsStatus: Status.loaded));
    } on CustomDioException catch (e) {
      if (_commentsNotReadable(e)) {
        emit(state.copyWith(
            countedComments: const [], countedCommentsStatus: Status.loaded));
        return;
      }
      emit(state.copyWith(countedCommentsStatus: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(countedCommentsStatus: Status.failed));
    }
  }

  Future<void> fetchGroupComments({bool refresh = false}) async {
    if (state.group == null) return;

    emit(state.copyWith(
        status: Status.loading, items: refresh ? [] : state.items));

    try {
      final result = await _commentsPaginationHelper
          .fetchData(refresh: refresh, params: {'groupId': state.group!.id});

      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax));
    } on CustomDioException catch (e) {
      if (_commentsNotReadable(e)) {
        emit(state.copyWith(
            status: Status.loaded, items: const [], hasReachedMax: true));
        return;
      }
      emit(state.copyWith(status: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(status: Status.failed));
    }
  }

  /// 40a: only users who can open the duel read its comments; anyone else
  /// gets 403 (or 404 for a duel that's gone). They see no comments, not an
  /// error.
  bool _commentsNotReadable(CustomDioException e) {
    final status = e.response?.statusCode;
    return status == 403 || status == 404;
  }

  DateTime? _pausedAt;

  /// The app went to the background: iOS takes the mic away and suspends us,
  /// so nothing we start now would finish cleanly.
  Future<void> onAppPaused() async {
    if (state.group == null || _pausedAt != null) return;
    _pausedAt = DateTime.now();
    log('⏸️ app paused in group ${state.group!.id}');
    // A half-recorded موال must not reach the audience by accident.
    if (_isRecordingMawal || _isRecording) {
      _mawalLog('app paused while recording — discarded');
      await cancelRecording();
    }
    clappingPlayer.cut();
    stopAllAudio();
  }

  /// Back from the background: events may have been missed while suspended.
  Future<void> onAppResumed() async {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (state.group == null || pausedAt == null) return;
    log('▶️ app resumed after ${DateTime.now().difference(pausedAt).inSeconds}s');

    // Resubscribe even if the socket survived: the server answers with a
    // fresh group:state (turn, roster, what is playing). A poet who dropped
    // off comes back from "away" this way.
    socketRepo.resubscribe();
  }

  // ---- live duel state (integration guide 05) ----

  int? _turnIndex;
  Map<String, dynamic>? _nowPlaying;
  Map<String, dynamic>? _lastMawal;
  Duration _serverOffset = Duration.zero;

  /// One موال per turn: the turn (by duel id) in which this phone sent
  /// its last one. Kept for the app's life, so leaving and coming back in
  /// the same turn doesn't give a second one.
  static final Map<int, int?> _mawalTurns = {};

  /// This poet already sent a موال in the turn running now.
  bool get myMawalUsed {
    final id = state.group?.id;
    return id != null &&
        _turnIndex != null &&
        _mawalTurns[id] == _turnIndex;
  }

  /// موال pressed: the next clip held on the mic goes out as a موال
  /// (instead of a verse). Off again once it's sent or thrown away, when
  /// the turn moves on, or by pressing موال again.
  final mawalArmed = ValueNotifier<bool>(false);

  List<int>? _turnArr;

  /// The current verse counter; sent with `send:audio` so a late client
  /// can't post into a turn that already moved.
  int? get turnIndex => _turnIndex;

  // The turn (29a): only `turn:changed` and `group:state` carry it.
  int? _round;
  int? _nextPoetId;

  /// The duel's round ("الجولة 2"), from 1.
  int? get round => _round;

  /// Who sings after the active poet; null when no turn runs.
  int? get nextPoetId => _nextPoetId;

  // 32a: the active poet's mic, from `turn:changed` and `group:state`.
  int? _recordingPoetId;
  String? _recordingState;

  /// What [poetId]'s mic is doing in their turn: `recording` or
  /// `uploading` (32a). Null otherwise.
  String? recordingStateOf(int? poetId) =>
      poetId != null && poetId == _recordingPoetId ? _recordingState : null;

  /// Why the turn last moved (`turn:changed`'s reason: `start`, `audio`,
  /// `skip`…); null after a `group:state` that moved it. The recorder says
  /// "skipped" instead of "your turn ended" when it drops a clip (42a).
  String? get lastTurnReason => _lastTurnReason;
  String? _lastTurnReason;

  /// [d]'s turn isn't older than the one we have.
  bool _isCurrentTurn(Map<String, dynamic> d) {
    final index = int.tryParse(d['turnIndex']?.toString() ?? '');
    return index == null || _turnIndex == null || index >= _turnIndex!;
  }

  /// Takes the turn from `turn:changed`, or from `group:state` ([force]).
  /// One older than ours is ignored. True when applied. A turn has no time
  /// limit (42a): it moves when the poet's verse is sent, a host skips it,
  /// or the poet's grace period runs out.
  bool _applyTurn(Map<String, dynamic> d, {bool force = false}) {
    final index = int.tryParse(d['turnIndex']?.toString() ?? '');
    if (!force && index != null && _turnIndex != null && index < _turnIndex!) {
      return false; // late or out of order
    }
    // A new turn: a موال armed in the last one isn't carried over.
    if (index != null && index != _turnIndex) mawalArmed.value = false;
    _turnIndex = index ?? _turnIndex;
    _round = int.tryParse(d['round']?.toString() ?? '') ?? _round;
    final active = int.tryParse(d['activePoetId']?.toString() ?? '');
    _nextPoetId = int.tryParse(d['nextPoetId']?.toString() ?? '');
    // 32a: set while the active poet records or sends; every other reason
    // clears it.
    _recordingPoetId = int.tryParse(d['recordingPoetId']?.toString() ?? '');
    final recording = d['recordingState']?.toString();
    _recordingState =
        recording == 'recording' || recording == 'uploading' ? recording : null;
    // The recorder, the stage and the seats follow the turn from here.
    _voiceStreamController.add({'groupId': state.group?.id, 'poetId': active});
    emit(state.copyWith(
        activePoetId: active, clearActivePoetId: active == null));
    duelTick.value++;
    return true;
  }

  /// Who sings each slot, by poet order: two poets `[0,0,1,1]` (two verses
  /// each), four `[0,1,2,3]`. From `group:state`, else by the poet count.
  List<int> get turnArr =>
      _turnArr ??
      ((state.group?.requiredPoets ?? 2) == 4
          ? const [0, 1, 2, 3]
          : const [0, 0, 1, 1]);

  /// The verse playing now / the last mawal, as the server stored them.
  Map<String, dynamic>? get nowPlaying => _nowPlaying;
  Map<String, dynamic>? get lastMawal => _lastMawal;

  /// The server clock (phone clock corrected by the last `group:state`).
  DateTime get serverNow => DateTime.now().add(_serverOffset);

  /// Short messages for the duel screen (a poet left, comments closed, …).
  final _noticeController = StreamController<String>.broadcast();
  Stream<String> get noticeStream => _noticeController.stream;

  StreamSubscription<SocketError>? _socketErrorSub;
  StreamSubscription<SocketError>? _blockedErrorSub;
  VoidCallback? _releaseErrorClaims;
  int _subscribeRetries = 0;
  Timer? _subscribeRetry;

  /// The role we asked for in `group:subscribe` (poet / manager / user).
  String _requestedRole = 'user';
  bool _watchingAsFallback = false;

  bool _isMe(Object? userId) =>
      userId != null && userId.toString() == currentUserId?.toString();

  bool _isThisGroup(Object? groupId) =>
      groupId == null || groupId.toString() == state.group?.id.toString();

  /// `group:state`: the whole live duel. Replaces what we had (never merge).
  void _applyDuelState(Map<String, dynamic> d) {
    final group = state.group!;
    group.status = GroupStatus.fromString(d['status']?.toString() ?? '');
    // A pool duel Laravel already marked finished is final, whatever an
    // older server state says.
    if (group.isPool && group.finishedAt != null) {
      group.status = GroupStatus.finished;
    }
    group.ownerId = d['ownerId']?.toString();
    // The pool duel's host (40a); a state without the key keeps the one
    // pool:started gave.
    if (d.containsKey('hostId')) group.hostId = d['hostId']?.toString();
    _applyCommentsEnabled(d['commentsEnabled']);
    _applyFlashesEnabled(d['flashesEnabled']);
    if (d['poets'] is List) {
      group.groupPoets = (d['poets'] as List)
          .map((p) => GroupMember.fromJson(Map<String, dynamic>.from(p)))
          .toList();
    }
    if (d['managers'] is List) {
      group.groupManagers = (d['managers'] as List)
          .map((m) => GroupMember.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }
    final members = int.tryParse(d['membersCount']?.toString() ?? '');
    if (members != null) group.membersCount = members;
    final applause = double.tryParse(d['applauseSpeed']?.toString() ?? '');
    if (applause != null) group.applauseSpeed = applause;
    final audience = double.tryParse(d['audienceSpeed']?.toString() ?? '');
    if (audience != null) group.audienceSpeed = audience;
    if (d['theme'] is Map) {
      try {
        group.theme =
            ThemeDetail.fromJson(Map<String, dynamic>.from(d['theme']));
      } catch (e) {
        log('could not read the theme in group:state: $e');
      }
    }
    final arr = d['turnArr'];
    if (arr is List && arr.isNotEmpty) {
      _turnArr = arr.map((e) => int.tryParse(e.toString()) ?? 0).toList();
    }
    _nowPlaying = d['nowPlaying'] is Map
        ? Map<String, dynamic>.from(d['nowPlaying'])
        : null;
    _lastMawal = d['lastMawal'] is Map
        ? Map<String, dynamic>.from(d['lastMawal'])
        : null;
    // 43a: a موال sung after the last verse began stopped its crowd.
    if (_mawalAfterVerse(_nowPlaying, _lastMawal)) {
      _crowdStoppedFor = _nowPlaying!['audioId']?.toString();
    }
    final serverTime = DateTime.tryParse(d['serverTime']?.toString() ?? '');
    if (serverTime != null) {
      _serverOffset = serverTime.difference(DateTime.now());
    }
    // A verse played: the opening is over. A موال ends it only live
    // (receive:mawal, from the poet on turn then): group:state can't tell
    // whose turn it was when its lastMawal was sung.
    if (_nowPlaying != null) _isOpeningTurn = false;
    // A group:state that moves the turn doesn't say why.
    final stateTurn = int.tryParse(d['turnIndex']?.toString() ?? '');
    if (stateTurn != null && stateTurn != _turnIndex) _lastTurnReason = null;
    // Comments we missed while away: reload the first page.
    final lastCommentId = d['lastCommentId']?.toString();
    final newest = state.items.where((c) => !c.isPending);
    if (lastCommentId != null &&
        newest.isNotEmpty &&
        newest.first.id != lastCommentId) {
      fetchGroupComments(refresh: true);
    }

    if (group.status != GroupStatus.started) stopAllAudio();
    _resumeNowPlaying();
    emit(state.copyWith(group: group));
    // The turn as it is now (29a): who, who next, and its time.
    _applyTurn(d, force: true);
  }

  /// The verse whose crowd the next poet already stopped with خلوها; a
  /// later group:state must not start it again.
  String? _dismissedAudioId;

  /// The خلوها cue before every verse: the room plays the verse from its
  /// `startedAt` + this (33).
  static const _verseCue = Duration(seconds: 2);

  /// After a (re)join: play the verse from where the room is now (server
  /// clock), then its crowd track. The room started it after the cue, so
  /// that's `serverNow − startedAt − cue`; negative while the cue still
  /// plays: the player waits that long, then plays from the start.
  void _resumeNowPlaying() {
    final np = _nowPlaying;
    if (state.group?.status != GroupStatus.started || np == null) return;
    // 43a: only a verse (`kind`; a server without the field sent verses).
    final kind = np['kind']?.toString();
    if (kind != null && kind != 'verse') return;
    if (np['audioId'] != null && np['audioId'] == _dismissedAudioId) return;
    final startedAt = DateTime.tryParse(np['startedAt']?.toString() ?? '');
    final position = startedAt == null
        ? Duration.zero
        : serverNow.difference(startedAt) - _verseCue;
    _voiceStreamController.add({
      'resumeNowPlaying': true,
      'audioId': np['audioId'],
      'originalFileUrl': np['audioUrl'],
      'audienceAudioUrl': np['audienceAudioUrl'],
      'repeatCount': np['repeatCount'],
      'repeatGapMs': np['repeatGapMs'],
      'positionMs': position.inMilliseconds,
      'durationMs': int.tryParse(np['durationMs']?.toString() ?? '') ?? 0,
    });
  }

  /// The repeat button: everyone replays the last verse and its crowd.
  void _replayLastVerse() {
    final np = _nowPlaying;
    if (np == null || np['audioUrl'] == null) return; // nothing played yet
    _dismissedAudioId = null;
    _crowdMutedFor = null; // a repeat replays it all, here too
    _crowdStoppedFor = null;
    _voiceStreamController.add({
      'resumeNowPlaying': true,
      'force': true,
      'audioId': np['audioId'],
      'originalFileUrl': np['audioUrl'],
      'audienceAudioUrl': np['audienceAudioUrl'],
      'repeatCount': np['repeatCount'],
      'repeatGapMs': np['repeatGapMs'],
      'positionMs': 0,
      'durationMs': int.tryParse(np['durationMs']?.toString() ?? '') ?? 0,
    });
  }

  // ---- pool duel (integration guide 10) ----

  final Set<int> _poolGroupIds = {};

  /// The host `pool:started` named for each pool duel (40a).
  final Map<int, String> _poolHostIds = {};
  DateTime? _poolStartAt;

  /// When a pool duel starts by itself (local clock), while counting down.
  DateTime? get poolStartAt => _poolStartAt;

  /// We came from `pool:started`: Node's group:state has no pool flag. It
  /// names the duel's one host too (40a).
  void markPoolDuel(int groupId, {String? hostId}) {
    _poolGroupIds.add(groupId);
    if (hostId != null && hostId.isNotEmpty) _poolHostIds[groupId] = hostId;
  }

  // ---- host rules (integration guide 09) ----

  /// The owner has every host control whatever role the socket subscribed
  /// with. While the server hasn't told us the owner yet (null until a poet
  /// or manager subscribed once), Laravel's creator stands in.
  bool get isOwner {
    final group = state.group;
    if (group == null) return false;
    final ownerId = group.ownerId;
    return ownerId != null ? _isMe(ownerId) : group.isCreator;
  }

  /// The role the server accepted for this socket (not the fallback).
  bool get _subscribedAs => socketRepo.subscribedRole == _requestedRole;

  /// Start / stop / finish, theme, speeds. A pool duel has one host
  /// (40a): the poet the server names in `hostId`, not every poet.
  bool get isHost {
    final group = state.group;
    if (group == null) return false;
    if (isOwner) return true;
    if (_requestedRole == 'manager' && _subscribedAs) return true;
    return group.isPool &&
        _requestedRole == 'poet' &&
        _subscribedAs &&
        group.hostId != null &&
        _isMe(group.hostId);
  }

  /// The host of a pool duel (the poet in `hostId`) while it waits or
  /// runs. Nobody owns a pool duel, and the server lets its host invite
  /// viewers, set the crowd's speeds and change the theme, besides start,
  /// stop and skip. Poets, managers, blocking, removing, editing and
  /// deleting stay refused there (checked on the server 2026-12-08).
  bool get isPoolHost {
    final group = state.group;
    return group != null && group.isPool && !group.isFinishedPool && isHost;
  }

  /// Nobody can remove the owner from the poets (25b), not even a
  /// manager: a performing owner leaves their seat themself. REST rows
  /// don't carry `isOwner`, so the owner's id is checked too.
  bool canRemovePoet(GroupMember m) =>
      state.group?.isPool != true &&
      (isOwner || (_requestedRole == 'manager' && _subscribedAs)) &&
      !m.isOwner &&
      m.id != state.group?.userId &&
      !_isMe(m.id);

  bool canRemoveManager(GroupMember m) =>
      state.group?.isPool != true && isOwner && !m.isOwner && !_isMe(m.id);

  /// The owner or an accepted manager in the room: they get the poets'
  /// join requests (30a). A pool duel takes no new poets.
  bool get canAnswerJoinRequests =>
      state.group?.isPool != true &&
      (isOwner || (_requestedRole == 'manager' && _subscribedAs));

  /// Accepts or rejects [request] without leaving the room (30a). Null when
  /// done, else the message to show. The row goes now; every other host's
  /// goes with `group:join-request-resolved`. Seats full (400) keeps it.
  Future<String?> answerJoinRequest(JoinRequest request,
      {required bool accept}) async {
    final groupId = state.group?.id;
    if (groupId == null) return null;
    try {
      final res = await repo.answerJoinRequest(
          groupId: groupId, poetId: request.poetId, accept: accept);
      _dropJoinRequest(request.requestId);
      if (res is Map && res.containsKey('data') && res['data'] == null) {
        return 'أجاب مشرف آخر على هذا الطلب';
      }
      return null;
    } on CustomDioException catch (e) {
      if (e.response?.statusCode == 403) joinRequests.value = const [];
      final text = e.backendError?.errorsString ?? e.message;
      return text == null || text.trim().isEmpty
          ? 'تعذر الرد على الطلب، حاول مرة أخرى'
          : text;
    } catch (_) {
      return 'تعذر الرد على الطلب، حاول مرة أخرى';
    }
  }

  void _dropJoinRequest(Object? requestId) {
    final id = int.tryParse(requestId?.toString() ?? '');
    if (id == null) return;
    final left = joinRequests.value.where((r) => r.requestId != id).toList();
    if (left.length != joinRequests.value.length) joinRequests.value = left;
  }

  /// Our own request to perform here was answered while we watch (30a).
  /// Laravel already made us a poet: take the seat now, as the server
  /// asks (`group:subscribe` with role poet).
  void _onMyJoinRequestAnswered(Object? status) {
    final group = state.group;
    if (group == null) return;
    if (status?.toString() == 'accepted') {
      group.isRequested = false;
      _noticeController.add('تم قبول طلبك، أنت الآن من شعراء المحاورة');
      if (_requestedRole == 'poet') return;
      group.myRole = 'poet';
      _requestedRole = 'poet';
      socketRepo.resubscribe(role: 'poet');
      emit(state.copyWith(group: group));
    } else if (status?.toString() == 'rejected') {
      // Still watching: the seat button comes back, to ask again (30a D10).
      group.isRequested = false;
      _noticeController.add('لم يُقبل طلب انضمامك كشاعر');
      emit(state.copyWith(group: group));
    }
  }

  bool get canDeleteGroup => state.group?.isPool != true && isOwner;

  // ---- skipping a turn (42a) ----

  /// A host (the owner, an accepted manager or a pool duel's host) may
  /// skip the active poet's turn, their own included, while the duel runs.
  bool get canSkipTurn =>
      isHost &&
      state.group?.status == GroupStatus.started &&
      state.group?.isFinishedPool != true &&
      state.activePoetId != null;

  /// Skips the rest of the active poet's turn. The room, us included, moves
  /// on with `turn:changed { reason: skip }`. Null when sent (or when the
  /// turn had already moved: `stale`), else what to tell the host.
  Future<String?> skipTurn() async {
    final group = state.group;
    if (group == null) return null;
    try {
      await socketRepo.skipTurn(groupId: group.id, turnIndex: _turnIndex);
      return null;
    } on AckError catch (e) {
      log('turn:skip refused: ${e.code} ${e.message}');
      return switch (e.code) {
        SocketErrorCode.stale => null, // the turn moved on already
        SocketErrorCode.forbidden => 'تخطّي الدور لمضيف المحاورة فقط',
        SocketErrorCode.conflict => 'المحاورة ليست جارية الآن',
        _ => 'تعذر تخطّي الدور، حاول مرة أخرى',
      };
    }
  }

  /// Tells the room whose turn a host skipped (`by` is the host).
  void _noticeSkip(int? skipped, Object? by) {
    final host = by is Map ? by : null;
    final hostId = host?['id'] ?? (host == null ? by : null);
    final hostName = host?['name']?.toString();
    final byMe = _isMe(hostId);
    final who = hostName == null || hostName.isEmpty ? 'المضيف' : hostName;
    if (skipped != null && _isMe(skipped)) {
      _noticeController.add(byMe ? 'تخطّيت دورك' : 'تخطّى $who دورك');
      return;
    }
    // A host who performs may skip their own turn.
    if (skipped != null && hostId?.toString() == skipped.toString()) {
      _noticeController.add('تخطّى $who دوره');
      return;
    }
    final name = skipped == null ? null : getActivePoet(skipped)?.userName;
    final whose = name == null || name.isEmpty ? 'الشاعر' : name;
    _noticeController
        .add(byMe ? 'تم تخطّي دور $whose' : 'تخطّى $who دور $whose');
  }

  // ---- blocking (41a / 41b) ----

  /// The owner or an accepted manager can block people from the duel; in a
  /// pool duel, only its host (52a), and only listeners (see canBlockUser).
  bool get canBlock {
    if (state.group?.isPool == true) return isPoolHost;
    return isOwner || (_requestedRole == 'manager' && _subscribedAs);
  }

  /// [userId] can be blocked by us: not ourselves, not the owner, and in a
  /// pool duel not one of its poets (the server refuses with 422, 52a).
  bool canBlockUser(Object? userId) {
    final group = state.group;
    if (!canBlock || group == null || userId == null || _isMe(userId)) {
      return false;
    }
    final ownerId = group.ownerId ?? group.userId.toString();
    if (userId.toString() == ownerId) return false;
    if (group.isPool &&
        (group.groupPoets ?? const <GroupMember>[])
            .any((p) => p.id?.toString() == userId.toString())) {
      return false;
    }
    return true;
  }

  /// Blocks [userId] from this duel: they leave the room at once and can't
  /// come back. Null when done, else what to tell the host.
  Future<String?> blockUser(int userId) async {
    final group = state.group;
    if (group == null) return null;
    try {
      await repo.blockUser(groupId: group.id, userId: userId);
      return null;
    } on CustomDioException catch (e) {
      return _blockErrorText(e, fallback: 'تعذر الحظر، حاول مرة أخرى');
    } catch (_) {
      return 'تعذر الحظر، حاول مرة أخرى';
    }
  }

  /// Lets [userId] back into this duel. Null when done, else what to say.
  Future<String?> unblockUser(int userId) async {
    final group = state.group;
    if (group == null) return null;
    try {
      await repo.unblockUser(groupId: group.id, userId: userId);
      return null;
    } on CustomDioException catch (e) {
      return _blockErrorText(e, fallback: 'تعذر إلغاء الحظر، حاول مرة أخرى');
    } catch (_) {
      return 'تعذر إلغاء الحظر، حاول مرة أخرى';
    }
  }

  /// Who this duel's hosts blocked.
  Future<List<GroupBlock>> fetchBlocks() async {
    final group = state.group;
    if (group == null) return const [];
    return repo.fetchBlocks(groupId: group.id);
  }

  /// 409 `duel_running`: a poet can't be blocked while the duel runs.
  String _blockErrorText(CustomDioException e, {required String fallback}) {
    final codes = e.backendError?.errorsList ?? const <String>[];
    if (e.response?.statusCode == 409 || codes.contains('duel_running')) {
      return 'لا يمكن حظر شاعر أثناء المحاورة، أوقفها أولاً';
    }
    final text = e.backendError?.message ?? e.message;
    return text == null || text.trim().isEmpty ? fallback : text;
  }

  /// Exactly the group's poet count, all connected (an away poet blocks the
  /// start). The server checks again either way.
  bool get canStart {
    final group = state.group;
    final poets = group?.groupPoets ?? const <GroupMember>[];
    return isHost &&
        poets.length == group!.requiredPoets &&
        poets.every((p) => !p.isAway);
  }

  /// Poets of this duel who are connected now (not in their grace period).
  int get connectedPoets => (state.group?.groupPoets ?? const <GroupMember>[])
      .where((p) => !p.isAway)
      .length;

  /// Why the duel can't start yet, or null once exactly the required poets
  /// are all connected (the server's start rule, guide 05 §3.8).
  String? get startBlockReason {
    final group = state.group;
    if (group == null) return null;
    final poets = group.groupPoets ?? const <GroupMember>[];
    final away = poets.where((p) => p.isAway).toList();
    if (away.isNotEmpty) {
      final names = away.map((p) => p.userName).whereType<String>().toList();
      return names.isEmpty
          ? 'بانتظار اتصال أحد الشعراء'
          : 'بانتظار اتصال ${names.join('، ')}';
    }
    final missing = group.requiredPoets - poets.length;
    if (missing == 1) return 'بانتظار انضمام شاعر';
    if (missing > 1) return 'بانتظار انضمام $missing شعراء';
    if (missing < 0) return 'عدد الشعراء أكبر من ${group.requiredPoets}';
    return null;
  }

  /// `member:away` / `member:back`: a poet or manager dropped off (keeps the
  /// place for the grace period) or came back.
  void _setPresence(Object? userId, String presence) {
    final group = state.group!;
    GroupMember update(GroupMember m) => m.id?.toString() == userId?.toString()
        ? m.copyWith(presence: presence)
        : m;
    group.groupPoets = group.groupPoets?.map(update).toList();
    group.groupManagers = group.groupManagers?.map(update).toList();
    emit(state.copyWith(group: group));
  }

  /// `group:new-poet` / `group:delete-manager`: the rosters changed.
  void _applyRoster(Map<String, dynamic> data) {
    final group = state.group!;
    // A grace-expiry removal has no ownerId key: keep the one we have.
    if (data.containsKey('ownerId'))
      group.ownerId = data['ownerId']?.toString();
    if (data['status'] != null) {
      group.status = GroupStatus.fromString(data['status'].toString());
    }
    if (data['group_managers'] is List) {
      group.groupManagers = (data['group_managers'] as List)
          .map((m) => GroupMember.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    }
    if (data['group_poets'] is List) {
      final socketPoets = (data['group_poets'] as List)
          .map((p) => GroupMember.fromJson(Map<String, dynamic>.from(p)))
          .toList();
      group.groupPoets = socketPoets;
      // Accepted poets who connected are kept for the invite sheet.
      group.databaseGroupPoets ??= [];
      for (final poet in socketPoets) {
        if (!group.databaseGroupPoets!.any((p) => p.id == poet.id)) {
          group.databaseGroupPoets!.add(poet);
        }
      }
    }
    final deleted = data['deletedMemberId']?.toString();
    if (deleted != null) {
      group.databaseGroupPoets?.removeWhere((p) => p.id.toString() == deleted);
      group.groupManagers?.removeWhere((p) => p.id.toString() == deleted);
      if (_isMe(deleted)) {
        // We are audience now; the screen tells the user and leaves.
        socketRepo.resubscribe(role: 'user');
        emit(state.copyWith(wasRemovedFromGroup: true));
      }
    }
    // No turn here any more (29a): a turn:changed follows a change.
    emit(state.copyWith(group: group));
  }

  /// `receive:<status>` from a host, or from the server: a pool duel's
  /// start, or a duel whose poets are gone. There is no auto-pause any more
  /// (42a): a duel runs on while every poet is away, until their grace
  /// period ends.
  void _applyStatus(Map<String, dynamic> data) {
    final group = state.group!;
    final status = data['status']?.toString() ?? '';
    _poolStartAt = null;
    // Pool duel: a poet who leaves (or whose grace ran out) ends it.
    final leftPoetId = data['leftPoetId']?.toString();
    if (status == 'finished' && leftPoetId != null) {
      // `group:new-poet` drops the leaver from the roster before
      // `receive:finished` arrives, so fall back to the remembered name.
      final id = int.tryParse(leftPoetId) ?? -1;
      final name = getActivePoet(id)?.userName ?? _poetNames[id];
      _leftPoetName = name;
      _noticeController.add(name != null
          ? 'غادر $name، انتهت المحاورة'
          : 'غادر أحد الشعراء، انتهت المحاورة');
    }
    if (status == 'finished' && group.isPool) {
      group.finishedAt ??= DateTime.now();
    }
    final flash = Flash(
        name: status == "started" ? "بدأت المحاورة" : "انتهت المحاورة",
        id: math.Random().nextInt(1000),
        filePath: status == "started"
            ? 'assets/voices/group_status_started.mp3'
            : "assets/voices/grooup_status_finished.mp3");
    _flashStreamController.add(flash);

    group.status = GroupStatus.fromString(status);
    // A start begins with the first poet (a stop sends the turn back).
    if (status == 'started') _isOpeningTurn = true;
    if (status != 'started') {
      _nowPlaying = null;
      stopAllAudio();
    }
    if (data['group_poets'] is List) {
      group.groupPoets = (data['group_poets'] as List)
          .map((p) => GroupMember.fromJson(Map<String, dynamic>.from(p)))
          .toList();
    }
    // Status only (29a): the turn, and the intro card with it, come in the
    // turn:changed that follows.
    emit(state.copyWith(group: group));
  }

  /// A duel that just started (`turn:changed`, reason `start`): the intro
  /// card, poets in turn order (`group_poets` comes so), the first poet.
  void _showIntro(int? firstPoetId) {
    final poets = state.group?.groupPoets;
    if (poets == null || poets.isEmpty) return;
    final arr = turnArr;
    var inARow = 1;
    while (inARow < arr.length && arr[inARow] == arr[0]) {
      inARow++;
    }
    _introController.add(DuelIntro(
      poets: List.of(poets),
      firstPoetId: firstPoetId,
      versesInARow: inARow,
    ));
  }

  /// Errors of the events this cubit sends; the rest get the app's
  /// fallback message.
  void _listenToDuelErrors() {
    if (_socketErrorSub != null) return;
    // turn:recording (32a), turn:skip (42a), send:flash and group:flashes
    // (47a) are answered in their ack: no fallback toast (the server sends
    // an error:handle as well).
    _releaseErrorClaims = SocketService.instance.claimErrors(const [
      'group:subscribe',
      'group:status',
      'turn:recording',
      'turn:skip',
      'send:flash',
      'group:flashes',
    ]);
    _statusErrorSub ??=
        SocketService.instance.errorsFor('group:status').listen((e) {
      if (state.group == null) return;
      log('group:status error: $e');
      if (e.code == SocketErrorCode.blockedFromGroup) {
        _onBlockedFromGroup();
        return;
      }
      if (e.code == SocketErrorCode.conflict) {
        // A finished pool duel can't be reopened (a stale screen sent a
        // status): say so and show it as finished. No retry.
        _noticeController.add(e.message ?? 'انتهت هذه المحاورة العشوائية');
        _markPoolFinished();
      } else {
        _noticeController.add(e.message ?? 'تعذر تغيير حالة المحاورة');
      }
    });
    // 41a: any other group action of a blocked user (flashes, gifts,
    // join requests...) answers blocked_from_group too.
    _blockedErrorSub ??= SocketService.instance.errors
        .where((e) => e.code == SocketErrorCode.blockedFromGroup)
        .listen((_) {
      if (state.group != null) _onBlockedFromGroup();
    });
    _socketErrorSub =
        SocketService.instance.errorsFor('group:subscribe').listen((e) {
      if (state.group == null) return;
      switch (e.code) {
        case SocketErrorCode.blockedFromGroup:
          _onBlockedFromGroup();
          break;
        case SocketErrorCode.forbidden:
          // Two refusals (34a). Asking for manager without the right on a
          // duel we may watch: the server joined us as audience, and its
          // group:state follows. Any other (a private duel we aren't a
          // member of) leaves us out of the room: subscribing as audience
          // again would only be refused again.
          final message = e.message ?? '';
          if (message.contains('joined as audience') ||
              message.contains('Not a manager')) {
            _noticeController.add('أنت تتابع المحاورة كمشاهد');
            socketRepo.resubscribe(role: 'user');
          } else {
            _showDuelUnavailable();
          }
          break;
        case SocketErrorCode.notFound:
          // The duel is gone (deleted, or a pool duel purged after it
          // ended), 34a: the same as a 404 from the details call.
          _showDuelUnavailable();
          break;
        case SocketErrorCode.upstream:
        case SocketErrorCode.server:
          // The access check failed (Laravel unreachable): we were not
          // joined. Watch as audience meanwhile and retry the real role.
          // Not when that audience subscribe is the one that failed: since
          // 34a it is checked too, and sending it again at once would loop.
          // The retry below brings both back.
          if (_requestedRole != 'user' &&
              socketRepo.subscribedRole != 'user') {
            if (!_watchingAsFallback) {
              _watchingAsFallback = true;
              _noticeController.add(
                  'تعذر التحقق من صلاحيتك الآن، تتابع المحاورة كمشاهد مؤقتاً');
            }
            // Every failed attempt leaves us out of the room: back in as
            // audience until the role check works.
            socketRepo.resubscribe(role: 'user');
          }
          if (_subscribeRetries < 4 && !(_subscribeRetry?.isActive ?? false)) {
            final wait = Duration(seconds: 3 << _subscribeRetries);
            _subscribeRetries++;
            _subscribeRetry = Timer(wait, () {
              if (!isClosed && state.group != null) {
                socketRepo.resubscribe(role: _requestedRole);
              }
            });
          }
          break;
        default:
          log('group:subscribe error: $e');
      }
    });
  }

  /// A host blocked us from this duel (41a): `group:kicked { reason:
  /// blocked }`, or `blocked_from_group` for something we tried. The screen
  /// says so and leaves; nothing subscribes or retries again until a duel
  /// is opened again (Laravel then hides this one: 404).
  void _onBlockedFromGroup() {
    _subscribeRetry?.cancel();
    if (state.blockedFromGroup) return;
    socketRepo.groupUnsubscribe();
    emit(state.copyWith(blockedFromGroup: true));
  }

  /// The server refused our subscribe (34a): we're not in the duel's room.
  /// The duel screen says it isn't available, like for a 404 from the
  /// details call. Nothing subscribes again (retry, app resume, reconnect)
  /// until a duel is opened again.
  void _showDuelUnavailable() {
    _subscribeRetry?.cancel();
    socketRepo.groupUnsubscribe();
    emit(state.copyWith(duelUnavailable: true));
  }

  // Add this new method near other audio-related methods
  void stopAllAudio() {
    _isAudioPlaying = false;
    _voiceStreamController.add({'stopAllAudio': true});
    emit(state.copyWith()); // Trigger rebuild
  }

  /// Duel state events. Returns false for the events handled by the
  /// listener below (audio, comments, flashes, repeat, theme, speeds).
  bool _handleDuelStateEvent(String eventName, Map<String, dynamic> data) {
    debugPrint('📥 $eventName'
        '${data.containsKey('turnIndex') ? ' turnIndex=${data['turnIndex']} poet=${data['poetId'] ?? data['activePoetId']}${data.containsKey('reason') ? ' reason=${data['reason']}' : ''}' : ''}'
        '${eventName == 'group:state' ? ' order=${(data['poets'] as List?)?.map((p) => (p as Map)['user']?['id'] ?? p['id']).toList()} arr=${data['turnArr']}' : ''}');
    switch (eventName) {
      case 'group:state':
        if (socketRepo.subscribedRole == _requestedRole) {
          _subscribeRetries = 0;
          _subscribeRetry?.cancel();
          _watchingAsFallback = false;
        }
        _applyDuelState(data);
        if (_awaitingJoinBacklog) {
          // The answer to our subscribe: the open requests come next.
          _awaitingJoinBacklog = false;
          _joinBacklogTimeout?.cancel();
          _joinBacklogTimeout = Timer(_joinBacklogWait, () {
            if (!isClosed) joinRequests.value = const [];
          });
        }
        return true;

      case 'member:away':
        _setPresence(data['userId'], 'away');
        return true;

      case 'member:back':
        _setPresence(data['userId'], 'online');
        return true;

      // The one event that says whose turn it is (29a).
      case 'turn:changed':
        if (!_isCurrentTurn(data)) return true; // late or out of order
        final previous = state.activePoetId;
        final reason = data['reason']?.toString();
        _lastTurnReason = reason;
        // 42a: before the turn moves, so that a skipped poet's recorder
        // has the last word ("…تم حذف التسجيل") when it drops their clip.
        if (reason == 'skip') _noticeSkip(previous, data['by']);
        // 43a: the duel stopped or finished: the crowd falls silent. A skip
        // isn't a stop: the crowd goes on until the next verse.
        if (reason == 'stop' || reason == 'finish') {
          _voiceStreamController.add({'stopCrowd': reason});
        }
        _applyTurn(data);
        if (reason == 'start') _showIntro(state.activePoetId);
        return true;

      // 41a: a host blocked us, or removed us as a poet or manager. The
      // server already took this socket out of the room.
      case 'group:kicked':
        if (data['reason']?.toString() == 'blocked') {
          _onBlockedFromGroup();
        } else if (!state.wasRemovedFromGroup) {
          _subscribeRetry?.cancel();
          emit(state.copyWith(wasRemovedFromGroup: true));
        }
        return true;

      case 'group:join-denied':
        if (isOwner && _requestedRole == 'poet') {
          // The owner isn't an accepted poet: host without performing.
          _requestedRole = 'manager';
          socketRepo.resubscribe(role: 'manager');
          return true;
        }
        // Not an accepted poet of this group: watch as audience.
        _noticeController.add('لست شاعراً في هذه المحاورة، تمت متابعتك كمشاهد');
        socketRepo.resubscribe(role: 'user');
        return true;

      // Join requests in the room (30a). The open ones come once per
      // subscribe, to hosts only, and replace the list.
      case 'group:join-requests':
        _awaitingJoinBacklog = false;
        _joinBacklogTimeout?.cancel();
        final requests = data['requests'];
        joinRequests.value = [
          if (requests is List)
            ...requests.map(JoinRequest.fromJson).whereType<JoinRequest>(),
        ];
        return true;

      case 'group:join-request':
        final request = JoinRequest.fromJson(data);
        if (request != null &&
            !joinRequests.value.any((r) => r.requestId == request.requestId)) {
          joinRequests.value = [...joinRequests.value, request];
        }
        return true;

      // Answered, by any host: off every host's list. For the poet who
      // asked, while watching this duel: accepted takes the poet seat.
      case 'group:join-request-resolved':
        _dropJoinRequest(data['requestId']);
        if (_isMe(data['poetId'])) _onMyJoinRequestAnswered(data['status']);
        return true;

      case 'group:new-poet':
      case 'group:delete-manager':
        _applyRoster(data);
        return true;

      case 'receive:not_started':
      case 'receive:started':
      case 'receive:stopped':
      case 'receive:finished':
        _applyStatus(data);
        return true;

      case 'group:starting':
        // Pool duel: every matched poet is here; it starts by itself at
        // `at` (server clock) unless someone is away by then.
        final at = DateTime.tryParse(data['at']?.toString() ?? '');
        if (at != null) {
          _poolStartAt = at.subtract(_serverOffset).toLocal();
          final secs = _poolStartAt!.difference(DateTime.now()).inSeconds;
          _noticeController
              .add('تبدأ المحاورة خلال ${secs < 0 ? 0 : secs} ثوانٍ');
          emit(state.copyWith(group: state.group));
        }
        return true;

      case 'memberUpdate':
        final count = int.tryParse(data['membersCount']?.toString() ?? '');
        if (count != null) state.group!.membersCount = count;
        emit(state.copyWith(group: state.group));
        return true;
    }
    return false;
  }

  // Update socket listener to handle comments
  void _setupSocketListeners() {
    _listenToDuelErrors();
    _listenToAudioErrors();
    socketRepo.onSubscribe = () {
      _awaitingJoinBacklog = true;
      _joinBacklogTimeout?.cancel();
    };
    socketRepo.onAnyEvent((eventName, rawData) {
      if (state.group == null || rawData is! Map) return;
      final Map<String, dynamic> data = Map<String, dynamic>.from(rawData);
      if (!_isThisGroup(data['groupId'])) return;
      _rememberPoetNames();
      // The listeners rebuild on the next frame, after this event applied.
      duelTick.value++;
      if (_handleDuelStateEvent(eventName, data)) return;

      switch (eventName) {
        case 'receive:mawal':
          // Only the poet whose turn it is opens the duel with a موال;
          // another poet's (any poet, any time) leaves them that choice.
          if (data['poetId']?.toString() == state.activePoetId?.toString()) {
            _isOpeningTurn = false;
          }
          // Send mawal flash first
          final flash = Flash(
              id: math.Random().nextInt(1000),
              name: 'موال',
              filePath: 'assets/voices/mawal.mp3');
          _flashStreamController.add(flash);

          _lastMawal = {
            'audioId': data['audioId'],
            'audioUrl': data['mawalUrl'],
            'poetId': data['poetId'],
            'startedAt': data['startedAt'],
            'durationMs': data['durationMs'],
          };
          // 43a: the last verse's looping crowd stops for good, for
          // everyone: it fades out now and doesn't come back after the
          // موال (nor when the verse still plays: it then gets none).
          final cutVerse = _nowPlaying?['audioId']?.toString();
          if (cutVerse != null) _crowdStoppedFor = cutVerse;
          _voiceStreamController.add({'stopCrowd': 'mawal'});
          // Everyone plays it, its singer too (they hear what went out).
          {
            final singer = data['poetId']; // removed from data below
            // Then after a short delay, send the voice data
            Future.delayed(const Duration(seconds: 2), () {
              // Never into this phone's open mic: another poet's موال can
              // come while we record (any poet, any time).
              if (micOpen) {
                _mawalLog('skipped a موال from $singer: recording');
                return;
              }
              _voiceStreamController.add(
                  {'mawalUrl': data['mawalUrl'], 'poetId': singer});
            });
          }
          // A mawal never changes the turn.
          data.remove('poetId');
          break;

        case 'receive:audio':
          _isOpeningTurn = false;
          // Sent at once with crowdStatus "pending"; the crowd track follows
          // as receive:audience-audio for the same audioId. `poetId` is the
          // singer; the new turn comes in the turn:changed after it (29a).
          _nowPlaying = {
            'audioId': data['audioId'],
            'audioUrl': data['originalFileUrl'],
            'audienceAudioUrl': data['audienceAudioUrl'],
            'poetId': data['poetId'],
            'startedAt': data['startedAt'],
            'durationMs': data['durationMs'],
          };
          if (data['audioId'] != null && data['audioId'] == _pendingAudioId) {
            _pendingAudioId = null; // my verse went through
          }
          if (data['originalFileUrl'] != null) {
            // The crowd fades out now (change 28). Busy until the verse
            // plays: with a crowd that ends by itself, the next poet's mic
            // would otherwise open during the cue, over the coming verse.
            _verseComingController.add(data['audioId']?.toString());
            setAudioPlaying(true);
            versePlaying = true;

            // Send khaloha flash first for audience audio
            final flash = Flash(
                name: "خلوها",
                id: math.Random().nextInt(1000),
                filePath: 'assets/voices/khalouha.wav');
            _flashStreamController.add(flash);
            // 33: the verse's file loads during the cue, so it can start
            // the moment the cue ends instead of only loading then.
            _voiceStreamController.add({
              'preloadVerseUrl': data['originalFileUrl'],
              'audioId': data['audioId'],
            });
            // Then after the cue, send the voice data
            Future.delayed(_verseCue, () {
              // This phone is recording a موال: the verse waits, so the mic
              // doesn't take it in; mawalDone() picks it up where it is.
              if (micOpen) return;
              // The crowd result can come during the خلوها flash, before
              // the player knows this verse: send what we know by now,
              // not the "pending" of receive:audio.
              final crowd = _nowPlaying?['audioId'] == data['audioId']
                  ? _nowPlaying!
                  : const <String, dynamic>{};
              _voiceStreamController.add({
                // 33: the singer too hears the server's file, not the local
                // recording, at the same moment as the room.
                'originalFileUrl': data['originalFileUrl'],
                'audienceAudioUrl':
                    crowd['audienceAudioUrl'] ?? data['audienceAudioUrl'],
                'repeatCount': crowd['repeatCount'],
                'repeatGapMs': crowd['repeatGapMs'],
                'noCrowd': crowd['crowdFailed'] == true,
                'audioId': data['audioId'],
                'groupId': data['groupId'],
              });
            });
          }
          break;

        case 'receive:audience-audio':
          // With how many times to play it and the gap (change 28).
          if (_nowPlaying != null &&
              _nowPlaying!['audioId'] == data['audioId']) {
            _nowPlaying!['audienceAudioUrl'] = data['audienceAudioUrl'];
            _nowPlaying!['repeatCount'] = data['repeatCount'];
            _nowPlaying!['repeatGapMs'] = data['repeatGapMs'];
          }
          _voiceStreamController.add({
            'crowdReady': true,
            'audioId': data['audioId'],
            'audienceAudioUrl': data['audienceAudioUrl'],
            'repeatCount': data['repeatCount'],
            'repeatGapMs': data['repeatGapMs'],
          });
          break;

        case 'receive:audience-audio-failed':
          if (_nowPlaying != null &&
              _nowPlaying!['audioId'] == data['audioId']) {
            _nowPlaying!['crowdFailed'] = true;
          }
          _voiceStreamController
              .add({'crowdFailed': true, 'audioId': data['audioId']});
          break;

        case 'receive:flash':
          final flash = Flash.fromJson(data);
          _flashStreamController.add(flash);
          final currentFlashes = List<Flash>.from(state.activeFlashes);
          currentFlashes.add(flash);
          emit(state.copyWith(activeFlashes: currentFlashes));
          break;

        case 'receive:gift':
          // Other rooms' gifts were dropped above (_isThisGroup).
          _giftStreamController.add(GiftEvent.fromJson(data));
          break;

        case 'receive:comment':
          final comment = Comment.fromJson(data);
          _commentStreamController.add(comment);
          _mergeComment(comment);
          break;
        case 'receive:repeat':
          // Only a relay ({ groupId, user }): every app, the sender
          // included, replays the last verse with its crowd from the URLs
          // it has.
          // Send repeat flash
          final flash1 = Flash(
              name: "خلوها",
              id: math.Random().nextInt(1000),
              filePath: 'assets/voices/khalouha.wav');
          _flashStreamController.add(flash1);
          final flash = Flash(
              id: math.Random().nextInt(1000),
              name: 'اعادة',
              filePath: 'assets/voices/repeat.mp3');
          _flashStreamController.add(flash);
          _replayLastVerse();
          break;
        case 'group:updated':
          if (data != null &&
              data is Map<String, dynamic> &&
              data.containsKey('theme')) {
            final updatedGroup = state.group!
              ..theme = ThemeDetail.fromJson(data['theme']);
            emit(state.copyWith(group: updatedGroup));
          }
        case 'group:comments-updated':
          // 40a: the host closed or reopened the comments. Everyone gets
          // it, the host too: the sheet changes from here.
          _applyCommentsEnabled(data['enabled'], notice: true);
          break;
        case 'group:flashes-updated':
          // 47a: a host turned flashes off or on; the host gets it too.
          _applyFlashesEnabled(data['enabled'], notice: true);
          break;
        case 'group:info-updated':
          // 39a: the owner changed the duel's name or picture (null: none).
          final group = state.group!;
          final name = data['name']?.toString();
          if (name != null && name.isNotEmpty) group.name = name;
          group.image = data['image']?.toString();
          break;
        case 'user:updated':
          _applyUserUpdate(data);
          break;
        case 'group:deleted':
          emit(state.copyWith(groupDeleteStatus: Status.loaded
              // socketUpdateStatus: Status.loaded,
              ));
          break;
        case 'receive:customSpeedAudio':
          _handleCustomSpeedAudio(data);
          break;
        default:
          log('Unhandled socket event: $eventName');
      }

      // No event here carries the turn (29a): only turn:changed.
      emit(state.copyWith(group: state.group));
    });
  }

  void _handleCustomSpeedAudio(Map<String, dynamic> data) {
    if (state.group == null) return;
    final updatedGroup = state.group!
      ..applauseSpeed = data['applauseSpeed'] != null
          ? double.tryParse(data['applauseSpeed'].toString()) ?? 1.0
          : state.group!.applauseSpeed;
    updatedGroup.audienceSpeed = data['audienceSpeed'] != null
        ? double.tryParse(data['audienceSpeed'].toString()) ?? 1.0
        : state.group!.audienceSpeed;
    emit(state.copyWith(group: updatedGroup));
  }

  Future<void> leaveGroupChannel({bool? groupLeave}) async {
    _reorderedPoets = null;
    final currentUser = user.getUser();
    if (currentUser == null) return;
    socketRepo.groupUnsubscribe(groupLeave: groupLeave);
  }

  void initializeGroupSocket() async {
    if (state.group == null) return;
    _leftPoetName = null;
    _poetNames.clear();
    _rememberPoetNames();

    // A poet seat kept on a user account watches as audience: the server
    // refuses it a join, and it is in the group all the same.
    if (state.group!.hasPrivileges ||
        state.group!.isGroupPoet ||
        state.group!.isJoined ||
        state.group!.hasKeptPoetSeat) {
      final currentUser = user.getUser();
      if (currentUser == null) return;
      await socketRepo.connect();
      _setupSocketListeners();
      _requestedRole = state.group!.isGroupPoet == true
          ? 'poet'
          : state.group!.hasPrivileges
              ? 'manager'
              : 'user';
      _watchingAsFallback = false;
      _subscribeRetries = 0;
      socketRepo.groupSubscribe(
        GroupMember.fromJson(
          {
            "groupId": state.group!.id,
            "id": currentUser.id,
            "name": currentUser.name,
            "image": currentUser.image,
            "role": state.group!.isGroupPoet == true
                ? "poet"
                : state.group!.hasPrivileges
                    ? "manager"
                    : "user"
          },
        ),
      );
    }
  }

  // Add this new method
  void resetPoetRecordingState() {
    _poetCanRecord = false;
    _isAudioPlaying = false;
    emit(state.copyWith()); // Trigger rebuild
  }

  Future<void> fetchGroupDetail(int groupId) async {
    // This cubit outlives a duel screen: the last duel's join requests
    // mustn't show in this one. Its hosts get the list on subscribe. Its
    // comments are open until this duel's group:state says otherwise.
    // A duel screen calls this from initState, while the framework is
    // building, and a duel screen below it may be listening: telling it now
    // fails ("markNeedsBuild during build"). Clear it right after the build.
    scheduleMicrotask(() {
      if (isClosed) return;
      joinRequests.value = const [];
      commentsEnabled.value = true;
      flashesEnabled.value = true;
    });
    // Leave previous group channel if exists
    audioPlayer = AudioPlayer();
    audienceAudioPlayer = AudioPlayer();
    mawalAudioPlayer = AudioPlayer();
    // Replaced, not left behind: a clap loop nobody holds would play on.
    clappingPlayer.dispose();
    clappingPlayer = ClapTrack();
    //  audioRecorder.stop();
    _isRecording = false;
    _isOpeningTurn = true;
    audioRecorder.onStateChanged().listen((state) {
      _isRecording = state == RecordState.record;
      _recordingStreamController.add(RecordingState(
        isRecording: _isRecording,
        duration: Duration.zero,
      ));
    });
    if (state.group != null) {
      leaveGroupChannel();
      resetPoetRecordingState(); // Reset recording state when leaving group
    }
    // A new duel starts clean: a "deleted" left from the last one would hide
    // this one's "تم حذف المحاورة" dialog (it shows on a change to loaded).
    emit(state.copyWith(
        groupDetailStatus: Status.loading,
        wasRemovedFromGroup: false,
        duelUnavailable: false,
        blockedFromGroup: false,
        groupDeleteStatus: Status.initial));
    try {
      final group = await repo.getGroupDetail(groupId: groupId);
      if (_poolGroupIds.contains(group.id)) {
        group.isPool = true;
        group.hostId = _poolHostIds[group.id];
      }
      _poolStartAt = null;
      emit(state.copyWith(groupDetailStatus: Status.loaded, group: group));
      _reorderedPoets = null;
      initializeGroupSocket();
      if (await secureStorage.hasAccessToken()) {
        fetchCountedComments();
      }
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, groupDetailStatus: Status.failed));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(groupDetailStatus: Status.failed));
    }
  }

  /// The server's comments switch (40a), open unless it says false. A
  /// change also tells the room when [notice] is set.
  void _applyCommentsEnabled(Object? value, {bool notice = false}) {
    final enabled = value?.toString() != 'false';
    if (commentsEnabled.value == enabled) return;
    commentsEnabled.value = enabled;
    if (notice) {
      _noticeController
          .add(enabled ? 'تم تفعيل التعليقات' : 'تم إيقاف التعليقات');
    }
  }

  /// The host closes ([enabled] false) or reopens the comments (40a). The
  /// sheet changes with `group:comments-updated`, which the host gets too.
  /// The ack only matters when the server already had that value: then no
  /// event comes, and the ack's value corrects ours.
  Future<void> setCommentsEnabled(bool enabled) async {
    final group = state.group;
    if (group == null || !isHost) return;
    try {
      final ack =
          await socketRepo.setComments(groupId: group.id, enabled: enabled);
      if (ack.containsKey('enabled')) {
        _applyCommentsEnabled(ack['enabled'], notice: true);
      }
    } on AckError catch (e) {
      log('group:comments refused: $e');
      _noticeController.add(e.code == SocketErrorCode.forbidden
          ? 'إيقاف التعليقات وتفعيلها لمضيف المحاورة فقط'
          : 'تعذر تغيير حالة التعليقات، حاول مرة أخرى');
    }
  }

  /// The server's flash switch (47a), on unless it says false. A change
  /// also tells the room when [notice] is set.
  void _applyFlashesEnabled(Object? value, {bool notice = false}) {
    final enabled = value?.toString() != 'false';
    if (flashesEnabled.value == enabled) return;
    flashesEnabled.value = enabled;
    if (notice) {
      _noticeController
          .add(enabled ? 'تم تفعيل الفلاشات' : 'تم إيقاف الفلاشات');
    }
  }

  /// A host turns flashes off ([enabled] false) or on (47a). Like the
  /// comments switch, the room hears `group:flashes-updated`; the ack only
  /// corrects us when the server already had that value.
  Future<void> setFlashesEnabled(bool enabled) async {
    final group = state.group;
    if (group == null || !isHost) return;
    try {
      final ack =
          await socketRepo.setFlashes(groupId: group.id, enabled: enabled);
      if (ack.containsKey('enabled')) {
        _applyFlashesEnabled(ack['enabled'], notice: true);
      }
    } on AckError catch (e) {
      log('group:flashes refused: $e');
      _noticeController.add(e.code == SocketErrorCode.forbidden
          ? 'هذا الإجراء للمضيف فقط'
          : 'تعذر تغيير حالة الفلاشات');
    }
  }

  /// Shows the comment as pending, sends `{ groupId, comment }`, and
  /// replaces it with the server copy when our own receive:comment comes.
  /// REST is only used when the socket is down (no idempotency key).
  Future<void> sendComment(String comment) async {
    final currentUser = user.getUser();
    final group = state.group;
    final text = comment.trim();
    if (currentUser == null || group == null || text.isEmpty) return;

    final pending = Comment(
      groupId: group.id.toString(),
      comment: text,
      userId: currentUser.id,
      userName: currentUser.name,
      userImage: currentUser.image ?? '',
      createdAt: DateTime.now(),
    );
    emit(state.copyWith(
      items: [pending, ...state.items],
      addCommentStatus: Status.loading,
    ));

    if (socketRepo.sendComment(groupId: group.id, comment: text)) return;
    try {
      final saved = await repo.postComment(groupId: group.id, comment: text);
      _mergeComment(saved);
    } on CustomDioException catch (e) {
      log('comment failed: $e');
      _onCommentRefused(text, _commentRefusalOf(e));
    } catch (e) {
      log('comment failed: $e');
      _onCommentRefused(text, SocketErrorCode.other);
    }
  }

  /// The server refused a comment ([text], when it's still pending): drop
  /// it and say why (40a). Closed comments close the input here too.
  void _onCommentRefused(String? text, SocketErrorCode code) {
    switch (code) {
      case SocketErrorCode.blockedFromGroup:
        // 41a: the screen leaves and says why.
        if (text != null) _dropPendingComment(text, failed: false);
        _onBlockedFromGroup();
      case SocketErrorCode.commentsDisabled:
        if (text != null) _dropPendingComment(text, failed: false);
        _applyCommentsEnabled(false);
        _noticeController.add('التعليقات مغلقة');
      case SocketErrorCode.forbidden || SocketErrorCode.notFound:
        if (text != null) _dropPendingComment(text, failed: false);
        _noticeController.add('لا يمكنك التعليق في هذه المحاورة');
      default:
        if (text != null) _dropPendingComment(text);
        _noticeController.add('تعذر إرسال التعليق، حاول مرة أخرى');
    }
  }

  /// A REST comment refusal (40a): 403 with `comments_disabled` or
  /// `forbidden` in `errors`, 404 for a duel that doesn't exist.
  SocketErrorCode _commentRefusalOf(CustomDioException e) {
    final codes = e.backendError?.errorsList ?? const <String>[];
    if (codes.contains('comments_disabled')) {
      return SocketErrorCode.commentsDisabled;
    }
    if (codes.contains('blocked_from_group')) {
      return SocketErrorCode.blockedFromGroup;
    }
    final status = e.response?.statusCode;
    if (status == 403 || codes.contains('forbidden')) {
      return SocketErrorCode.forbidden;
    }
    if (status == 404) return SocketErrorCode.notFound;
    return SocketErrorCode.other;
  }

  /// A comment from the server: replaces our pending copy, or is added.
  void _mergeComment(Comment comment) {
    final items = List<Comment>.from(state.items);
    if (comment.id.isNotEmpty && items.any((c) => c.id == comment.id)) return;
    final i = items.indexWhere((c) =>
        c.isPending &&
        c.userId == comment.userId &&
        c.comment == comment.comment);
    if (i == -1) {
      items.insert(0, comment);
    } else {
      items[i] = comment;
    }
    emit(state.copyWith(items: items, addCommentStatus: Status.loaded));
  }

  /// [failed] lets the sheet show its generic error too: off when a
  /// specific message says why instead (40a).
  void _dropPendingComment(String text, {bool failed = true}) {
    final items = List<Comment>.from(state.items)
      ..removeWhere((c) => c.isPending && c.comment == text);
    emit(state.copyWith(
        items: items,
        addCommentStatus: failed ? Status.failed : Status.initial));
  }

  /// Sends a flash (47a: with an ack). It plays from the server's
  /// receive:flash, which reaches the sender too: playing it here as well
  /// made the sender hear every flash twice. Its comment line comes as a
  /// receive:comment.
  Future<void> sendFlash({required Flash flash, required int groupId}) async {
    emit(state.copyWith(sendFlashStatus: Status.loading));
    try {
      await socketRepo.sendFlash(flash: flash, groupId: groupId);
      emit(state.copyWith(sendFlashStatus: Status.loaded));
    } on AckError catch (e) {
      log('send:flash refused: $e');
      emit(state.copyWith(sendFlashStatus: Status.initial));
      switch (e.code) {
        case SocketErrorCode.flashesDisabled:
          _applyFlashesEnabled(false);
          _noticeController.add('الفلاشات مغلقة');
        case SocketErrorCode.rateLimited:
          _noticeController.add('انتظر قليلاً قبل إرسال فلاش آخر');
        case SocketErrorCode.blockedFromGroup:
          _onBlockedFromGroup();
        default:
          _noticeController.add('تعذر إرسال الفلاش، حاول مرة أخرى');
      }
    }
  }

  void removeFlash(Flash flash) {
    if (!isClosed) {
      final currentFlashes = List<Flash>.from(state.activeFlashes);
      currentFlashes.remove(flash);
      emit(state.copyWith(activeFlashes: currentFlashes));
    }
  }

  Future<void> saveGroup(CreateGroupDto dto, {int? groupId}) async {
    emit(state.copyWith(
        saveGroupStatus: Status.loading, groupDeleteStatus: Status.initial));
    try {
      final group = await repo.saveGroup(dto: dto, groupId: groupId);
      emit(state.copyWith(saveGroupStatus: Status.loaded, group: group));
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, saveGroupStatus: Status.failed));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(saveGroupStatus: Status.failed));
    }
  }

  /// 35: invites a user picked from the suggestions. Null when it worked,
  /// else the server's message (seats full, already invited...) for the
  /// sheet to show. The sheet stays open, so more people can be invited.
  Future<String?> inviteUser(
      int userId, int groupId, InvitedUserRole role) async {
    try {
      await repo.inviteUser(userId: userId, groupId: groupId, role: role);
      return null;
    } on CustomDioException catch (e) {
      final message = e.backendError?.message;
      return message != null && message.trim().isNotEmpty
          ? message
          : (e.message ?? 'تعذر إرسال الدعوة');
    } catch (e) {
      log('invite failed: $e');
      return 'تعذر إرسال الدعوة';
    }
  }

  /// 35: who matches [q] on the invite sheet for [role]. Throws the
  /// CustomDioException (403, 429...) for the sheet to handle.
  Future<List<InviteSuggestion>> inviteSuggestions(
          int groupId, String q, InvitedUserRole role) =>
      repo.fetchInviteSuggestions(groupId: groupId, q: q, role: role);

  Future<void> joinGroup(int groupId,
      {bool? fromGroupScreen, String role = "user"}) async {
    emit(state.copyWith(
        joinGroupStatus: Status.loading, joiningGroupId: groupId));
    try {
      await repo.joinGroup(groupId: groupId, role: role);
      if (state.group != null) {
        role == "user"
            ? state.group!.isJoined = true
            : state.group!.isRequested = true;
      }
      emit(state.copyWith(joinGroupStatus: Status.loaded));
      if (fromGroupScreen == true) {
        initializeGroupSocket();
      }
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, joinGroupStatus: Status.failed));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(joinGroupStatus: Status.failed));
    }
  }

  Future<void> leaveGroup(int groupId,
      {String? destinationScreen, dynamic arguments}) async {
    state.destinationScreen = null;
    state.destinationArguments = null;
    emit(state.copyWith(
        leaveGroupStatus: Status.loading,
        leavingGroupId: groupId,
        destinationScreen: null,
        destinationArguments: null));

    print("state.destinationScreen ${state.destinationScreen}");
    print("destinationScreen $destinationScreen");
    try {
      await repo.leaveGroup(groupId: groupId);
      if (state.group != null) {
        state.group!.isJoined = false;
        state.group!.isRequested = false;
      }
      emit(state.copyWith(
          leaveGroupStatus: Status.loaded,
          destinationScreen: destinationScreen,
          destinationArguments: arguments));
    } on CustomDioException catch (e) {
      emit(state.copyWith(e: e, leaveGroupStatus: Status.failed));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(leaveGroupStatus: Status.failed));
    }
  }

  void removeMember(int memberId, InvitedUserRole role) {
    if (state.group == null || (!isOwner && !isHost)) return;

    socketRepo.removeMember(state.group!.id, memberId, role);
  }

  bool _poetCanRecord = false;

  bool get poetCanStartRecording => _poetCanRecord;

  /// خلوها on the opening turn: nothing is playing yet, the poet just skips
  /// the موال and records the first verse.
  void skipOpeningMawal() {
    _isOpeningTurn = false;
    _poetCanRecord = true;
    emit(state.copyWith());
  }

  Future<void> stopAudiencePlayback() async {
    _isAudioPlaying = false;
    _dismissedAudioId = _nowPlaying?['audioId']?.toString();
    _voiceStreamController.add({
      'stopAudience': true,
      'groupId': state.group?.id,
      'poetId': state.activePoetId
    });
    emit(state.copyWith());

    // Reset recording permission after stopping audience
    _poetCanRecord = true;
  }

  /// The verse whose crowd this phone muted by pressing record (33 rule 6).
  String? _crowdMutedFor;

  /// 43a: the verse whose looping crowd a موال stopped for good: one sung
  /// here, or in the room before we came back (group:state's lastMawal
  /// after the verse began). A repeat replays it all.
  String? _crowdStoppedFor;

  /// Whether a موال stopped verse [audioId]'s looping crowd (43a).
  bool isCrowdStoppedFor(String? audioId) =>
      audioId != null && audioId == _crowdStoppedFor;

  /// [mawal] began after [verse] did (both from the server's clock).
  static bool _mawalAfterVerse(
      Map<String, dynamic>? verse, Map<String, dynamic>? mawal) {
    final verseAt = DateTime.tryParse(verse?['startedAt']?.toString() ?? '');
    final mawalAt = DateTime.tryParse(mawal?['startedAt']?.toString() ?? '');
    return verseAt != null && mawalAt != null && !mawalAt.isBefore(verseAt);
  }

  /// 33 rule 6: this user pressed record (a verse or a موال). The crowd
  /// fades out on this phone only and doesn't come back for that verse, so
  /// the mic doesn't take it in; the other phones keep playing it. A verse
  /// or another poet's موال still playing here stops too (only a موال can
  /// start during a verse); after a موال the verse is picked up again
  /// ([mawalDone]), its crowd still muted.
  void muteCrowdForRecording() {
    final audioId = _nowPlaying?['audioId']?.toString();
    if (audioId != null) _crowdMutedFor = audioId;
    if (isAudioPlaying) _voiceStreamController.add({'muteCrowd': true});
    _poetCanRecord = true;
  }

  /// Set by the voice bar: it is taking a verse right now (a موال records
  /// in this cubit's own recorder).
  bool Function()? isVerseCapturing;

  /// This phone's mic is open (a verse or a موال). Room audio isn't played
  /// meanwhile, so the mic doesn't take it in: another poet's موال is
  /// skipped here, a verse waits until the mic closes, and flashes are
  /// silent.
  bool get micOpen => _isRecording || (isVerseCapturing?.call() ?? false);

  /// The voice bar is done with a موال (sent or thrown away): the flag goes,
  /// and this phone joins the verse still playing in the room, if it held
  /// it back or stopped it while recording (its crowd stays muted).
  void mawalDone() {
    _isRecordingMawal = false;
    _resumeNowPlaying();
  }

  /// Whether this phone muted the crowd of verse [audioId] (33 rule 6).
  bool isCrowdMutedFor(String? audioId) =>
      audioId != null && audioId == _crowdMutedFor;

  /// The verse itself, not its crowd, is playing on this phone: from
  /// receive:audio until the player says it ended. A verse can't be
  /// recorded over it (خلوها first); the crowd can (33).
  bool versePlaying = false;

  void resetRecordingPermission() {
    _poetCanRecord = false;
    emit(state.copyWith());
  }

  /// Uploads the mawal, then sends its id. Allowed any time for a poet of
  /// the group; it never changes the turn.
  Future<void> sendMawalMessage(File audioFile, int activePoetIndex) async {
    final group = state.group;
    if (group == null) return;
    // Emit local event for immediate handling by the sender
    _voiceStreamController.add({
      'localMawal': true,
      'poetId': activePoetIndex,
      'currentPoetId': user.getUser()?.id
    });
    // This turn's موال is used from now (the stage hides its button on
    // localMawal, above). A failed upload gives it back.
    final previous = _mawalTurns[group.id];
    _mawalTurns[group.id] = _turnIndex;
    mawalArmed.value = false;
    final upload = await _uploadAudio(audioFile, kind: 'mawal');
    if (upload == null) {
      _mawalTurns[group.id] = previous;
      return;
    }
    socketRepo.sendMawal(
        groupId: group.id, audioId: upload['audioId'].toString());
  }

  Future<void> handleRepeat() async {
    if (state.group == null) {
      log('❌ Cannot repeat: No active group');
      return;
    }

    if (currentUserId == null || state.activePoetId != currentUserId) {
      log('❌ Not your turn to repeat');
      return;
    }

    if (!_isRecording) {
      log('❌ Can only repeat while recording');
      return;
    }

    try {
      // Stop current recording
      // await stopRecording();
      await audioRecorder.stop();

      // Send the repeat event through socket
      socketRepo.sendRepeat(state.group!.id);

      // Emit event to replay previous audience locally
      _voiceStreamController.add({
        'replayPreviousAudience': true,
        'currentPoetId': currentUserId,
        'poetId': currentUserId
      });
    } catch (e) {
      log('❌ Error handling repeat: $e');
    }
  }

  /// The poet whose leaving ended this pool duel, if we know.
  String? get leftPoetName => _leftPoetName;
  String? _leftPoetName;

  /// Every poet seen in this duel (id → name), so a poet who already left
  /// the roster can still be named.
  /// 39a: `user:updated { id, name, username, image }` for a poet or
  /// manager of this duel (it also comes for chat peers): every copy of
  /// that person shows the new name and picture at once. The roster, the
  /// comments in the sheet, and (through [profileUpdates]) on the stage.
  void _applyUserUpdate(Map<String, dynamic> data) {
    final id = int.tryParse(data['id']?.toString() ?? '');
    if (id == null) return;
    final name = data['name']?.toString();
    final username = data['username']?.toString();
    final image = data['image']?.toString();
    List<GroupMember>? patch(List<GroupMember>? list) => list
        ?.map((m) => m.id == id
            ? m.withProfile(name: name, username: username, image: image)
            : m)
        .toList();
    final group = state.group!;
    group.groupPoets = patch(group.groupPoets);
    group.databaseGroupPoets = patch(group.databaseGroupPoets);
    group.groupManagers = patch(group.groupManagers);
    if (name != null && _poetNames.containsKey(id)) _poetNames[id] = name;
    if (name != null) {
      Comment byAuthor(Comment c) =>
          c.userId == id ? c.withAuthor(name: name, image: image) : c;
      emit(state.copyWith(
        items: state.items.map(byAuthor).toList(),
        countedComments: state.countedComments?.map(byAuthor).toList(),
      ));
    }
    if (!_profileUpdateController.isClosed) _profileUpdateController.add(data);
  }

  final Map<int, String> _poetNames = {};
  void _rememberPoetNames() {
    for (final poet in state.group?.groupPoets ?? const <GroupMember>[]) {
      final name = poet.userName;
      if (poet.id != null && name != null) _poetNames[poet.id!] = name;
    }
  }

  StreamSubscription<SocketError>? _statusErrorSub;

  /// Shows the duel as finished (the server refused a status on it).
  void _markPoolFinished() {
    final group = state.group;
    if (group == null) return;
    group.status = GroupStatus.finished;
    if (group.isPool) group.finishedAt ??= DateTime.now();
    _poolStartAt = null;
    _nowPlaying = null;
    _recordingPoetId = null;
    _recordingState = null;
    stopAllAudio();
    emit(state.copyWith(
        group: group, activePoetId: null, clearActivePoetId: true));
  }

  void changeGroupStatus(int groupId, String newStatus) {
    // A finished pool duel is final: don't even ask.
    if (state.group?.isFinishedPool == true) {
      _noticeController.add('انتهت هذه المحاورة العشوائية');
      return;
    }
    socketRepo.sendGroupStatus(groupId, newStatus, poets: _reorderedPoets);
    _reorderedPoets = null; // Clear after sending
  }

  void updateReorderedPoets(List<GroupMember> poets) {
    _reorderedPoets = poets;
    state.group!.groupPoets = _reorderedPoets;
  }

  void updateGroupTheme(ThemeDetail theme) {
    state.group!.theme = theme;
    emit(state.copyWith(group: state.group));
  }

  void deleteGroup(int groupId) {
    emit(state.copyWith(groupDeleteStatus: Status.loading));
    socketRepo.deleteGroup(groupId);
  }

  @override
  Future<void> close() {
    _socketErrorSub?.cancel();
    _blockedErrorSub?.cancel();
    _statusErrorSub?.cancel();
    _audioErrorSub?.cancel();
    _releaseAudioErrorClaims?.call();
    _subscribeRetry?.cancel();
    _releaseErrorClaims?.call();
    _noticeController.close();
    _flashStreamController.close();
    _giftStreamController.close();
    _commentStreamController.close();
    _profileUpdateController.close();
    _voiceStreamController.close();
    _introController.close();
    _verseComingController.close();
    duelTick.dispose();
    mawalArmed.dispose();
    crowdMix.dispose();
    _joinBacklogTimeout?.cancel();
    joinRequests.dispose();
    micBarSpace.dispose();
    poetTyping.dispose();
    poetReorderMode.dispose();
    commentsEnabled.dispose();
    flashesEnabled.dispose();
    micOpened.dispose();
    audioRecorder.dispose();
    _recordingStreamController.close();
    audioPlayer.dispose();
    audienceAudioPlayer.dispose();
    clappingPlayer.dispose();
    mawalAudioPlayer.dispose();
    return super.close();
  }
}

// Add this class to handle recording state
enum MawalToggleResult {
  started,
  sent,
  tooShort,
  blockedByVoiceClip,
  failed,
  busy,

  /// The poet already sent a موال in this turn.
  alreadyUsed
}

class RecordingState {
  final bool isRecording;
  final Duration duration;

  RecordingState({
    required this.isRecording,
    required this.duration,
  });
}
