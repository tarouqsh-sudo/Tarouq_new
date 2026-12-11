import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:animate_do/animate_do.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/local/stage_actions.dart';
import 'package:tarouq/app/features/group/local/voice_clip_recorder.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/group/utils/stage_insets.dart';
import 'package:tarouq/app/features/group/widgets/next_step_glow.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';

/// WhatsApp-style recorder for the poet's turn, and the poet's comment
/// field: type in the bar and the mic turns into send, leave it empty and
/// hold the mic to record. No sheet to open to comment.
///
/// * hold the mic to record
/// * slide towards the text to cancel
/// * slide up to lock (hands-free); then pause ⏸ to preview or ➤ to send
/// * releasing the mic opens the preview (play / delete / send), because the
///   client wants poets to hear a verse before it goes out — set
///   [_sendOnRelease] to true for WhatsApp's exact "release sends" behaviour
class VoiceRecorder extends StatefulWidget {
  const VoiceRecorder({super.key});

  @override
  State<VoiceRecorder> createState() => _VoiceRecorderState();
}

enum _Mode {
  idle,
  starting, // waiting for the recorder to start, finger still down
  holding,
  locked,
  finishing, // stopping the recorder
  preview,
  sending,
  cancelled, // short "deleted" animation
}

class _VoiceRecorderState extends State<VoiceRecorder>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const bool _sendOnRelease = false;
  static const Duration _minClipLength = Duration(milliseconds: 800);
  static const Duration _maxVerseLength = Duration(seconds: 60);
  static const double _cancelDistance = 120;
  static const double _lockDistance = 90;

  /// Drawn size of the round button.
  static const double _buttonSize = 42;

  /// Touch area of the round button — larger than what's drawn so the small
  /// button is still easy to press and hold.
  static const double _hitSize = 60;
  static const double _barHeight = 42;
  static const double _tapSlop = 18;

  late final GroupCubit groupCubit;

  /// A comment typed in the bar (idle only); while it has text the round
  /// button sends it instead of recording.
  final TextEditingController _commentCtrl = TextEditingController();
  final FocusNode _commentFocus = FocusNode();
  bool get _hasText => _commentCtrl.text.trim().isNotEmpty;
  final VoiceClipRecorder _clip = VoiceClipRecorder();

  int? _activePoetId;

  /// Whether it was my turn the last time we looked. Remembered rather than
  /// re-derived, because by the time we hear about a turn change the cubit
  /// may already answer "not my turn" for the old poet too.
  bool _wasMyTurn = false;
  StreamSubscription? _voiceSubscription;
  StreamSubscription<RecordingState>? _recordingSubscription;
  StreamSubscription<double>? _levelSubscription;

  _Mode _mode = _Mode.idle;
  bool _external = false; // recording started by the موال button
  bool _isMawal = false;
  bool _releasedWhileStarting = false;

  /// 32a: the server knows our verse is recording (or sending), and hasn't
  /// had the verse or a `cancelled` since.
  bool _toldRecording = false;

  /// Increments on every new hold, so a slow start can tell it is stale.
  int _holdGeneration = 0;

  // Gesture
  int? _pointerId;
  Offset _downPosition = Offset.zero;
  Offset _drag = Offset.zero;
  Axis? _dragAxis;

  // Capture
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;
  Duration _elapsed = Duration.zero;
  final List<double> _samples = [];

  // Preview
  File? _previewFile;
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  Duration _position = Duration.zero;
  Duration _clipLength = Duration.zero;
  bool _playing = false;

  // Made on first use, only while recording. dispose() must not make them:
  // by then the element is gone, and a new ticker can't look up TickerMode
  // ("Looking up a deactivated widget's ancestor is unsafe"), which breaks
  // the rest of the tree's teardown.
  AnimationController? _pulseController;
  AnimationController get _pulse => _pulseController ??= AnimationController(
      vsync: this, duration: const Duration(milliseconds: 650))
    ..repeat(reverse: true);
  AnimationController? _shimmerController;
  AnimationController get _shimmer =>
      _shimmerController ??= AnimationController(
          vsync: this, duration: const Duration(milliseconds: 1600))
        ..repeat();

  static void _log(String m) => debugPrint('🎙️ [VoiceRecorder] $m');

  bool get _isCapturing =>
      _mode == _Mode.starting ||
      _mode == _Mode.holding ||
      _mode == _Mode.locked;

  bool get _isMyTurn =>
      _activePoetId != null &&
      groupCubit.canRecordInCurrentTurn(_activePoetId!);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    groupCubit = context.read<GroupCubit>();
    // Lets the موال button know not to start a second recording while this
    // bar is recording or previewing its own clip.
    groupCubit.isVoiceClipActive =
        () => !_external && _mode != _Mode.idle && _mode != _Mode.cancelled;
    // This bar's mic is taking a verse (a موال records in the cubit).
    groupCubit.isVerseCapturing = () => !_external && _isCapturing;
    _activePoetId = groupCubit.state.activePoetId;
    _wasMyTurn = _isMyTurn;
    _commentFocus.addListener(_onTypingChanged);
    _commentCtrl.addListener(_onTextChanged);

    _voiceSubscription = groupCubit.voiceStream.listen((data) {
      if (!GroupCubit.carriesTurn(data)) return;
      _onActivePoetChanged(
          data['poetId'] == null ? null : int.parse(data['poetId'].toString()));
    });
    _recordingSubscription =
        groupCubit.recordingStream.listen(_onCubitRecordingState);

    _playerStateSubscription = _player.playerStateStream.listen((s) {
      if (!mounted) return;
      if (s.processingState == ProcessingState.completed) {
        _player.pause();
        _player.seek(Duration.zero);
      }
      setState(() => _playing =
          s.playing && s.processingState != ProcessingState.completed);
    });
    _positionSubscription = _player.positionStream.listen((p) {
      if (mounted) setState(() => _position = p);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _commentFocus.removeListener(_onTypingChanged);
    _commentCtrl.removeListener(_onTextChanged);
    _commentFocus.dispose();
    _commentCtrl.dispose();
    groupCubit.isVoiceClipActive = null;
    groupCubit.isVerseCapturing = null;
    _voiceSubscription?.cancel();
    _recordingSubscription?.cancel();
    _levelSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _ticker?.cancel();
    _pulseController?.dispose();
    _shimmerController?.dispose();
    _player.dispose();
    if (_external) {
      _clip.detach();
    }
    _clip.dispose();
    VoiceClipRecorder.deleteClip(_previewFile);
    // No mic bar any more: the live comments may use the bottom again.
    // After the frame: the widget tree is locked while this State goes.
    final cubit = groupCubit;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      cubit.clearMicBar(this);
      if (!cubit.isClosed) cubit.poetTyping.value = false;
    });
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // External events
  // ---------------------------------------------------------------------------

  /// The موال button records through the cubit's own recorder. Show that
  /// recording here as a locked one so it can be paused/previewed or sent.
  /// The OS takes the mic away in the background and the finger-up event
  /// never arrives, so wrap up whatever is in progress like WhatsApp does:
  /// a held or locked clip goes to preview, playback pauses.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused &&
        state != AppLifecycleState.hidden) {
      return;
    }
    _log('app went to background in mode $_mode');
    switch (_mode) {
      case _Mode.starting:
        _releasedWhileStarting = true;
        break;
      case _Mode.holding:
        _releaseHold();
        break;
      case _Mode.locked:
        // The موال recording belongs to the cubit; leave it alone.
        if (!_external) _finishToPreview();
        break;
      case _Mode.preview:
        _player.pause();
        break;
      default:
        break;
    }
  }

  void _onCubitRecordingState(RecordingState state) {
    if (!mounted) return;
    if (state.isRecording && _mode == _Mode.idle) {
      _log('موال recording detected');
      _external = true;
      _isMawal = groupCubit.isRecordingMawal;
      _clip.attach(groupCubit.audioRecorder);
      _beginCapture();
      setState(() => _mode = _Mode.locked);
    } else if (!state.isRecording && _external && _mode == _Mode.locked) {
      // Stopped by pressing موال again: the cubit already sent it.
      _clip.detach();
      _resetToIdle();
    }
  }

  void _onActivePoetChanged(int? poetId) {
    if (!mounted) return;
    final wasMyTurn = _wasMyTurn;
    setState(() => _activePoetId = poetId);
    final isMyTurn = _isMyTurn;
    _wasMyTurn = isMyTurn;
    // A موال isn't tied to the turn (any poet, any time): it carries on.
    if (wasMyTurn && !isMyTurn && _mode != _Mode.idle && !_isMawal) {
      // 42a: a host may skip our turn, also while we record.
      final skipped = groupCubit.lastTurnReason == 'skip';
      _log(
          'turn moved on (${skipped ? 'skipped' : 'ended'}) — discarding clip');
      _discard(
          message: skipped
              ? 'تم تخطّي دورك، حُذف التسجيل'
              : 'انتهى دورك، تم حذف التسجيل');
    }
  }

  // ---------------------------------------------------------------------------
  // Comment typed in the bar
  // ---------------------------------------------------------------------------

  void _onTypingChanged() {
    if (!mounted) return;
    // The live comments rise with the keyboard too.
    groupCubit.poetTyping.value = _commentFocus.hasFocus;
    setState(() {});
  }

  // The round button turns from mic to send and back.
  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _sendComment() {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    if (!groupCubit.commentsEnabled.value) {
      AppSnackbars.showSnackBar(context, 'التعليقات مغلقة', primaryColor);
      return;
    }
    groupCubit.sendComment(text);
    _commentCtrl.clear();
    _commentFocus.unfocus();
  }

  // ---------------------------------------------------------------------------
  // Gesture on the round button
  // ---------------------------------------------------------------------------

  void _onPointerDown(PointerDownEvent e) {
    if (_pointerId != null) {
      _log('ignored: still tracking pointer #$_pointerId');
      return; // ignore a second finger
    }
    _pointerId = e.pointer;
    _downPosition = e.position;
    // A typed comment: the button is send, released as a tap.
    if (_mode == _Mode.idle && _hasText) return;
    // `cancelled` is only the short "deleted" animation: the mic is
    // already usable again.
    if (_mode == _Mode.idle || _mode == _Mode.cancelled) _beginHold();
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointerId) return;
    if (_mode == _Mode.holding) _updateDrag(e.position - _downPosition);
  }

  void _onPointerUp(PointerEvent e) {
    if (e.pointer != _pointerId) return;
    _pointerId = null;
    final isTap =
        (e.position - _downPosition).distance < _tapSlop && e is PointerUpEvent;

    switch (_mode) {
      case _Mode.idle:
        if (isTap && _hasText) _sendComment();
        break;
      case _Mode.starting:
        _releasedWhileStarting = true;
        break;
      case _Mode.holding:
        _releaseHold();
        break;
      case _Mode.locked:
        if (isTap) _finishAndSend();
        break;
      case _Mode.preview:
        if (isTap) _sendPreview();
        break;
      default:
        break;
    }
  }

  /// Why I can't record a verse now, or null when I can. Shown next to the
  /// mic before any tap, and as a snackbar when the mic is pressed anyway.
  String? _blockReason() {
    switch (groupCubit.state.group?.status) {
      case GroupStatus.started:
        break;
      case GroupStatus.stopped:
        return 'المحاورة متوقفة مؤقتاً';
      case GroupStatus.finished:
        return 'انتهت المحاورة';
      default:
        return 'المحاورة لم تبدأ بعد';
    }
    if (_activePoetId == null) return 'بانتظار تحديد الدور';
    if (!_isMyTurn) {
      final name = groupCubit.getActivePoet(_activePoetId!)?.userName;
      // 29a: the server says who sings next.
      final next = groupCubit.nextPoetId != null &&
          groupCubit.nextPoetId == groupCubit.currentUserId;
      if (name == null) return 'الدور لشاعر غير متصل الآن، انتظر قليلاً';
      return next ? 'أنت التالي · انتظر دور $name' : 'انتظر دور $name';
    }
    // A موال may start over a verse (it stops on this phone meanwhile).
    if (groupCubit.mawalArmed.value) return null;
    // 33: the crowd may still play (pressing record fades it out on this
    // phone); only the verse itself must be over, or stopped with خلوها.
    if (groupCubit.versePlaying) return 'اضغط «خلوها» أولاً ثم سجّل';
    return null;
  }

  bool _canStartRecording() {
    final reason = _blockReason();
    if (reason == null) return true;
    _log('cannot record: $reason');
    AppSnackbars.showSnackBar(context, reason, primaryColor);
    return false;
  }

  Future<void> _beginHold() async {
    if (!_canStartRecording()) return;
    // Recording now, not typing: the keyboard goes.
    _commentFocus.unfocus();
    // 33 rule 6: the crowd fades out on this phone, for good for this verse.
    groupCubit.muteCrowdForRecording();

    final generation = ++_holdGeneration;
    setState(() {
      _mode = _Mode.starting;
      _drag = Offset.zero;
      _dragAxis = null;
      _releasedWhileStarting = false;
      _external = false;
      // موال armed on the stage: this clip goes out as the موال.
      _isMawal = groupCubit.mawalArmed.value;
      _elapsed = Duration.zero;
      _samples.clear();
    });
    await _player.stop();
    groupCubit.resetRecordingPermission();

    // The mic opens now: a flash voice still playing stops first.
    groupCubit.micOpened.value++;
    final started = await _clip.start();
    if (!mounted) return;
    if (generation != _holdGeneration) {
      // A newer press took over while this one was starting.
      if (started) await _clip.cancel();
      return;
    }

    if (!started) {
      _resetToIdle();
      AppSnackbars.showSnackBar(
          context, 'تعذر بدء التسجيل، حاول مرة أخرى', redColor);
      return;
    }
    if (_mode != _Mode.starting) {
      // Discarded while starting (e.g. the turn moved on).
      await _clip.cancel();
      return;
    }
    if (_releasedWhileStarting) {
      await _clip.cancel();
      _resetToIdle();
      _showHoldHint();
      return;
    }

    HapticFeedback.mediumImpact();
    _beginCapture();
    setState(() => _mode = _Mode.holding);
    _tellServer('recording');
  }

  /// 32a: tells the server what our verse's mic is doing, for the room to
  /// see on our seat. Only our own verse in our turn, never a موال.
  /// `uploading` and `cancelled` only follow a `recording` we sent.
  void _tellServer(String recordingState) {
    if (_external || _isMawal) return;
    if (recordingState == 'recording') {
      if (!_isMyTurn) return;
      _toldRecording = true;
    } else {
      if (!_toldRecording) return;
      if (recordingState == 'cancelled') {
        _toldRecording = false;
        // The turn moved on: the server cleared it already.
        if (!_isMyTurn) return;
      }
    }
    groupCubit.sendTurnRecording(recordingState);
  }

  void _updateDrag(Offset delta) {
    if (_dragAxis == null && delta.distance > 8) {
      _dragAxis =
          delta.dx.abs() > delta.dy.abs() ? Axis.horizontal : Axis.vertical;
    }
    setState(() {
      _drag = switch (_dragAxis) {
        Axis.horizontal => Offset(delta.dx, 0),
        Axis.vertical => Offset(0, math.min(0, delta.dy)),
        null => Offset.zero,
      };
    });

    if (_cancelProgress >= 1) {
      HapticFeedback.heavyImpact();
      _discard(animate: true);
    } else if (_lockProgress >= 1) {
      HapticFeedback.selectionClick();
      setState(() {
        _mode = _Mode.locked;
        _drag = Offset.zero;
      });
    }
  }

  double get _cancelProgress {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ((rtl ? _drag.dx : -_drag.dx) / _cancelDistance).clamp(0.0, 1.0);
  }

  double get _lockProgress => (-_drag.dy / _lockDistance).clamp(0.0, 1.0);

  void _releaseHold() {
    if (_stopwatch.elapsed < _minClipLength) {
      _discard();
      _showHoldHint();
      return;
    }
    if (_sendOnRelease) {
      _finishAndSend();
    } else {
      _finishToPreview();
    }
  }

  // ---------------------------------------------------------------------------
  // Capture / finish
  // ---------------------------------------------------------------------------

  void _beginCapture() {
    _samples.clear();
    _stopwatch
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted) return;
      setState(() => _elapsed = _stopwatch.elapsed);
      // The server refuses verses over 60 s: stop in time and keep the take.
      if (!_external &&
          _elapsed >= _maxVerseLength &&
          (_mode == _Mode.holding || _mode == _Mode.locked)) {
        _log('reached ${_maxVerseLength.inSeconds}s — stopping');
        AppSnackbars.showSnackBar(
            context, 'وصلت للحد الأقصى ٦٠ ثانية', primaryColor);
        _finishToPreview();
      }
    });
    _levelSubscription?.cancel();
    _levelSubscription = _clip.levels.listen((level) {
      if (!mounted) return;
      setState(() {
        _samples.add(level);
        if (_samples.length > 600) _samples.removeAt(0);
      });
    });
  }

  void _endCapture() {
    _stopwatch.stop();
    _ticker?.cancel();
    _levelSubscription?.cancel();
  }

  Future<File?> _stopRecording() async {
    _endCapture();
    setState(() => _mode = _Mode.finishing);
    final file = await _clip.stop();
    if (file == null && mounted) {
      _resetToIdle();
      AppSnackbars.showSnackBar(context, 'تعذر حفظ التسجيل', redColor);
    }
    return file;
  }

  Future<void> _finishToPreview() async {
    final sw = Stopwatch()..start();
    final file = await _stopRecording();
    if (file == null || !mounted) return;
    try {
      _clipLength = await _player.setFilePath(file.path) ?? _elapsed;
    } catch (e) {
      _log('preview load failed: $e');
      _clipLength = _elapsed;
    }
    _log('preview ready after ${sw.elapsedMilliseconds}ms');
    if (!mounted) return;
    setState(() {
      _previewFile = file;
      _position = Duration.zero;
      _mode = _Mode.preview;
    });
  }

  Future<void> _finishAndSend() async {
    final file = await _stopRecording();
    if (file == null || !mounted) return;
    _previewFile = file;
    await _sendPreview();
  }

  Future<void> _sendPreview() async {
    final file = _previewFile;
    if (file == null) return;
    // Only a verse needs the turn; a موال can be sent any time.
    if (!_isMawal && !_isMyTurn) {
      _discard(message: 'انتهى دورك، تم حذف التسجيل');
      return;
    }
    setState(() => _mode = _Mode.sending);
    await _player.stop();
    _tellServer('uploading');
    try {
      await groupCubit
          .sendRecordedClip(file, isMawal: _isMawal)
          .timeout(const Duration(seconds: 15));
      _log('clip sent (mawal: $_isMawal)');
      // The verse moves the turn and clears the recording on the server.
      _toldRecording = false;
      HapticFeedback.lightImpact();
    } catch (e) {
      _log('send failed: $e');
      // The clip is gone: give the turn its own time back.
      _tellServer('cancelled');
      if (mounted) {
        AppSnackbars.showSnackBar(context, 'تعذر إرسال التسجيل', redColor);
      }
    }
    _previewFile = null; // the cubit owns the file now
    _resetToIdle();
  }

  /// Throws the clip away. The UI updates first and the mic is usable again
  /// immediately; stopping the recorder/player and deleting the file happen
  /// in the background, so they can never block the next press.
  Future<void> _discard({String? message, bool animate = false}) async {
    _tellServer('cancelled');
    final wasCapturing = _isCapturing;
    final previewFile = _previewFile;
    _previewFile = null;
    _endCapture();
    // Started before the state change: `_clip.cancel()` releases the recorder
    // synchronously, so a new press can't reuse it.
    final cleanup = Future.wait([
      if (wasCapturing) _clip.cancel(),
      _player.stop(),
      VoiceClipRecorder.deleteClip(previewFile),
    ]).catchError((Object e) {
      _log('cleanup after discard failed: $e');
      return <void>[];
    });

    if (!mounted) return;
    if (animate) {
      setState(() => _mode = _Mode.cancelled);
    } else {
      _resetToIdle();
    }
    if (message != null) {
      AppSnackbars.showSnackBar(context, message, primaryColor);
    }

    await cleanup;
    if (animate) {
      await Future.delayed(const Duration(milliseconds: 700));
      // A new recording may already have started during the animation.
      if (mounted && _mode == _Mode.cancelled) _resetToIdle();
    }
  }

  void _resetToIdle() {
    final mawalDone = _external || _isMawal;
    _endCapture();
    // A موال sent or thrown away: the cubit drops its flags and this phone
    // joins the verse it held back meanwhile, if any.
    if (mawalDone && !groupCubit.isClosed) {
      groupCubit.mawalArmed.value = false;
      groupCubit.mawalDone();
    }
    if (!mounted) return;
    setState(() {
      _mode = _Mode.idle;
      _external = false;
      _isMawal = false;
      _drag = Offset.zero;
      _dragAxis = null;
      _elapsed = Duration.zero;
      _samples.clear();
      _playing = false;
      _position = Duration.zero;
    });
  }

  void _showHoldHint() {
    if (!mounted) return;
    AppSnackbars.showSnackBar(
        context, 'اضغط مطولاً على المايك للتسجيل', primaryColor);
  }

  Future<void> _togglePlayback() async {
    if (_playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  void _seekToFraction(double fraction) {
    if (_clipLength == Duration.zero) return;
    _player.seek(Duration(
        milliseconds:
            (_clipLength.inMilliseconds * fraction.clamp(0.0, 1.0)).round()));
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  /// My picture on my mic seat: my entry in the duel's poets, the same
  /// one my stage seat shows, kept current by `user:updated` (39a). Null
  /// (the icon) when I have none.
  String? _myImage(GroupState state) {
    final me = groupCubit.currentUserId;
    final group = state.group;
    if (me == null || group == null) return null;
    for (final poets in [group.groupPoets, group.databaseGroupPoets]) {
      for (final poet in poets ?? const <GroupMember>[]) {
        if (poet.id == me) return poet.userImage;
      }
    }
    return null;
  }

  String _format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GroupCubit, GroupState>(
      listenWhen: (previous, current) =>
          previous.activePoetId != current.activePoetId,
      listener: (context, state) => _onActivePoetChanged(state.activePoetId),
      child: BlocBuilder<GroupCubit, GroupState>(
        builder: (context, state) {
          // Over the keyboard while typing a comment; else down towards
          // the bottom edge, like the viewers' comment field.
          final keyboard = MediaQuery.viewInsetsOf(context).bottom;
          return Positioned(
            bottom: _commentFocus.hasFocus && keyboard > 0
                ? _aboveKeyboard(context, keyboard)
                : 1.h + stageBottomGap(context),
            left: 3.w,
            right: 3.w,
            child: FadeInUp(
              delay: const Duration(milliseconds: 700),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // The bar's height, with its gap to the bottom, keeps the
                  // live comments above it.
                  _ReportHeight(
                    onHeight: (h) => groupCubit.reportMicBar(this, h + 1.h),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // My own picture: gold while it's my turn.
                        _MyFace(imageUrl: _myImage(state), active: _isMyTurn),
                        const SizedBox(width: 8),
                        Expanded(child: _pill()),
                        // no gap: the button's touch area already pads it
                        _actionButton(),
                      ],
                    ),
                  ),
                  // What the duel waits for (or "your turn"), on the
                  // pill's top edge, out of the field's way.
                  if (_mode == _Mode.idle && !_commentFocus.hasFocus)
                    PositionedDirectional(
                      start: 44 + 8 + 16,
                      top: 0,
                      child: _statusTag(),
                    ),
                  if (_mode == _Mode.holding || _mode == _Mode.starting)
                    PositionedDirectional(
                      end: (_hitSize - 40) / 2,
                      // above the enlarged (x1.45) button while holding
                      bottom: _hitSize / 2 + _buttonSize * 1.45 / 2 + 10,
                      child: _lockCapsule(),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// While typing: just above the keyboard. Measured from the bottom of
  /// the screen's Stack, which stays above the screen's own bottom even
  /// with the keyboard up.
  double _aboveKeyboard(BuildContext context, double keyboard) {
    final stack = context.findAncestorRenderObjectOfType<RenderStack>();
    if (stack == null || !stack.attached || !stack.hasSize) {
      return keyboard + 1.h;
    }
    final stackBottom = stack.localToGlobal(Offset(0, stack.size.height)).dy;
    final keyboardTop = screenHeight(context) - keyboard;
    return math.max(0.0, stackBottom - keyboardTop) + 1.h;
  }

  Widget _pill() {
    final String key;
    final Widget content;
    switch (_mode) {
      case _Mode.idle:
        key = 'idle';
        content = _idleContent();
        break;
      case _Mode.starting:
      case _Mode.holding:
        key = 'holding';
        content = _holdingContent();
        break;
      case _Mode.locked:
      case _Mode.finishing:
        key = 'locked';
        content = _lockedContent();
        break;
      case _Mode.preview:
      case _Mode.sending:
        key = 'preview';
        content = _previewContent();
        break;
      case _Mode.cancelled:
        key = 'cancelled';
        content = _cancelledContent();
        break;
    }

    // Gold edge while the mic is the next step (my turn, nothing to wait
    // for); red while recording; the app's green edge for the preview and
    // while typing; a faint one otherwise.
    final typing = _mode == _Mode.idle && _commentFocus.hasFocus;
    final ready =
        _mode == _Mode.idle && !typing && !_hasText && _blockReason() == null;
    final recording = _mode == _Mode.starting ||
        _mode == _Mode.holding ||
        _mode == _Mode.locked ||
        _mode == _Mode.finishing;
    final reviewing = _mode == _Mode.preview || _mode == _Mode.sending;
    const gold = Color(0xffD9B25F);
    const red = Color(0xffD93A3A);
    final (
      Color fill,
      Color edge,
      double edgeWidth,
      Color glow,
      double glowAlpha
    ) = recording
        ? (const Color(0xffFFF6F5), red.withOpacity(0.6), 1.4, red, 0.22)
        : reviewing
            ? (
                Colors.white,
                primaryColor.withOpacity(0.45),
                1.4,
                primaryColor,
                0.16
              )
            : ready
                ? (const Color(0xffFFFBF0), gold, 1.4, gold, 0.28)
                : (
                    Colors.white.withOpacity(0.95),
                    primaryColor.withOpacity(typing ? 0.5 : 0.18),
                    typing ? 1.4 : 1.0,
                    primaryColor,
                    0.12
                  );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: _barHeight,
      padding: const EdgeInsetsDirectional.only(start: 5, end: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(_barHeight / 2),
        border: Border.all(color: edge, width: edgeWidth),
        boxShadow: [
          BoxShadow(
            color: glow.withOpacity(glowAlpha),
            blurRadius: ready || recording ? 14 : 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: KeyedSubtree(key: ValueKey(key), child: content),
      ),
    );
  }

  Widget _timer({Color color = blackColor}) {
    return Text(
      _format(_elapsed),
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  Widget _blinkingMic() {
    return FadeTransition(
      opacity: Tween(begin: 0.25, end: 1.0).animate(_pulse),
      child: const Icon(Icons.mic, color: Colors.red, size: 22),
    );
  }

  /// The comment field. What the duel waits for is in [_statusTag].
  Widget _idleContent() {
    return ValueListenableBuilder<bool>(
      valueListenable: groupCubit.commentsEnabled,
      builder: (context, enabled, _) {
        if (!enabled && _commentFocus.hasFocus) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _commentFocus.unfocus());
        }
        final hint = Ts.bodySmall.copyWith(
          fontSize: 13.5.sp,
          height: 1.2,
          letterSpacing: 0,
          color: const Color(0xff3E5150).withOpacity(0.7),
        );
        final group = groupCubit.state.group;
        return Row(
          children: [
            // All the comments, in the sheet.
            Tooltip(
              message: 'كل التعليقات',
              child: GestureDetector(
                onTap: () => openAllComments(context),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primaryColor.withOpacity(0.08),
                  ),
                  child: Icon(
                      enabled
                          ? Icons.chat_bubble_outline_rounded
                          : Icons.lock_outline_rounded,
                      size: 17,
                      color: primaryColor.withOpacity(0.7)),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: enabled
                  ? TextField(
                      controller: _commentCtrl,
                      focusNode: _commentFocus,
                      maxLines: 1,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendComment(),
                      // A tap anywhere else closes the keyboard.
                      onTapOutside: (_) => _commentFocus.unfocus(),
                      cursorColor: primaryColor,
                      style: Ts.bodySmall.copyWith(
                          fontSize: 13.5.sp,
                          height: 1.2,
                          letterSpacing: 0,
                          color: const Color(0xff1F2B29)),
                      decoration: InputDecoration.collapsed(
                          hintText: 'أضف تعليقاً…', hintStyle: hint),
                    )
                  : Text('التعليقات مغلقة',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: hint),
            ),
            // Flash and gift, always on the page; aside while typing.
            if (group != null && !_commentFocus.hasFocus && !_hasText)
              FlashGiftButtons(group: group),
          ],
        );
      },
    );
  }

  /// "دورك الآن" in gold, or why the mic waits, on the pill's top edge.
  Widget _statusTag() {
    // Rebuilt on every duel event and audio change: the reason follows the
    // turn and the crowd (GroupCubit.duelTick).
    return ListenableBuilder(
      listenable:
          Listenable.merge([groupCubit.duelTick, groupCubit.mawalArmed]),
      builder: (context, _) {
        final reason = _blockReason();
        final ready = reason == null;
        final mawal = groupCubit.mawalArmed.value;
        final IconData icon = ready
            ? Icons.mic_rounded
            : switch (groupCubit.state.group?.status) {
                GroupStatus.started => Icons.hourglass_top_rounded,
                GroupStatus.stopped => Icons.pause_rounded,
                GroupStatus.finished => Icons.flag_rounded,
                _ => Icons.schedule_rounded,
              };
        final fg = ready ? const Color(0xff3A2A06) : Colors.white;
        return Container(
          constraints: BoxConstraints(maxWidth: 62.w),
          height: 19,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            gradient: ready
                ? const LinearGradient(
                    colors: [Color(0xffFFE29A), Color(0xffD9A93F)])
                : null,
            color: ready ? null : primaryColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white, width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 11, color: fg),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  ready
                      ? mawal
                          ? 'الموال · اضغط مطولاً على المايك'
                          : 'دورك الآن · اضغط مطولاً على المايك'
                      : reason,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10.5,
                      height: 1.1,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w700,
                      color: fg),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _holdingContent() {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final progress = _cancelProgress;
    return Row(
      children: [
        _blinkingMic(),
        const SizedBox(width: 6),
        _timer(color: const Color(0xffD93A3A)),
        Expanded(
          child: Opacity(
            opacity: (1 - progress * 1.2).clamp(0.0, 1.0),
            child: Transform.translate(
              // the hint follows the finger a little, like WhatsApp
              offset: Offset((rtl ? 1 : -1) * progress * 30, 0),
              child: _slideToCancelHint(rtl),
            ),
          ),
        ),
      ],
    );
  }

  Widget _slideToCancelHint(bool rtl) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, child) {
        final t = _shimmer.value;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) => LinearGradient(
            begin: rtl ? Alignment.centerLeft : Alignment.centerRight,
            end: rtl ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              secondaryGrayColor,
              secondaryGrayColor.withOpacity(0.25),
              secondaryGrayColor,
            ],
            stops: [
              (t - 0.25).clamp(0.0, 1.0),
              t,
              (t + 0.25).clamp(0.0, 1.0),
            ],
          ).createShader(rect),
          child: child,
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // explicit LTR so the icon is not auto-mirrored
          Icon(rtl ? Icons.keyboard_arrow_right : Icons.keyboard_arrow_left,
              textDirection: TextDirection.ltr, size: 20),
          const Flexible(
            child: Text('اسحب للإلغاء',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _lockedContent() {
    final finishing = _mode == _Mode.finishing;
    return Row(
      children: [
        _iconButton(
          icon: Icons.delete_outline_rounded,
          color: Colors.red,
          onTap: finishing ? null : () => _discard(animate: true),
        ),
        _blinkingMic(),
        const SizedBox(width: 4),
        _timer(color: const Color(0xffD93A3A)),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 26,
            child: _Waveform(samples: _samples, live: true),
          ),
        ),
        const SizedBox(width: 6),
        // pause = stop and listen before sending
        GestureDetector(
          onTap: finishing ? null : _finishToPreview,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.red, width: 1.6),
            ),
            child: const Icon(Icons.pause_rounded, color: Colors.red, size: 20),
          ),
        ),
      ],
    );
  }

  Widget _previewContent() {
    final total = _clipLength.inMilliseconds;
    final progress =
        total == 0 ? 0.0 : (_position.inMilliseconds / total).clamp(0.0, 1.0);
    final shown =
        _playing || _position > Duration.zero ? _position : _clipLength;
    final sending = _mode == _Mode.sending;

    return Row(
      children: [
        _iconButton(
          icon: Icons.delete_outline_rounded,
          color: Colors.red,
          onTap: sending ? null : () => _discard(animate: true),
        ),
        _iconButton(
          icon: _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          color: primaryColor,
          size: 28,
          onTap: sending ? null : _togglePlayback,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final rtl = Directionality.of(context) == TextDirection.rtl;
              double fractionAt(double dx) {
                final f = dx / constraints.maxWidth;
                return rtl ? 1 - f : f;
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) =>
                    _seekToFraction(fractionAt(d.localPosition.dx)),
                onHorizontalDragUpdate: (d) =>
                    _seekToFraction(fractionAt(d.localPosition.dx)),
                child: SizedBox(
                  height: 30,
                  child: _Waveform(
                    samples: _samples,
                    progress: progress,
                    showPlayhead: true,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _format(shown),
          style: TextStyle(
            fontSize: 13,
            color: secondaryGrayColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _cancelledContent() {
    return Row(
      children: [
        Swing(
          duration: const Duration(milliseconds: 600),
          child: const Icon(Icons.delete_rounded, color: Colors.red, size: 24),
        ),
        const SizedBox(width: 8),
        Texts.xSmall('تم حذف التسجيل', color: secondaryGrayColor),
      ],
    );
  }

  Widget _iconButton({
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
    double size = 24,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Icon(icon,
            color: onTap == null ? color.withOpacity(0.4) : color, size: size),
      ),
    );
  }

  Widget _lockCapsule() {
    final p = _lockProgress;
    return ZoomIn(
      duration: const Duration(milliseconds: 200),
      child: Container(
        width: 40,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(p > 0.9 ? Icons.lock_rounded : Icons.lock_open_rounded,
                color: Color.lerp(secondaryGrayColor, primaryColor, p),
                size: 20),
            const SizedBox(height: 4),
            Transform.translate(
              offset: Offset(0, -6 * p),
              child: Icon(Icons.keyboard_arrow_up_rounded,
                  color: secondaryGrayColor, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton() {
    final holding = _mode == _Mode.holding || _mode == _Mode.starting;
    final busy = _mode == _Mode.finishing || _mode == _Mode.sending;
    final comment = _mode == _Mode.idle && _hasText;
    final showSend =
        comment || _mode == _Mode.locked || _mode == _Mode.preview || busy;
    final enabled = _mode != _Mode.idle || _isMyTurn || comment;

    // While holding, the button follows the finger (clamped) like WhatsApp.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dx = holding
        ? (rtl
            ? _drag.dx.clamp(0.0, _cancelDistance)
            : _drag.dx.clamp(-_cancelDistance, 0.0))
        : 0.0;
    final dy = holding ? _drag.dy.clamp(-_lockDistance, 0.0) : 0.0;

    // Part of the field: tapping send doesn't close the keyboard first.
    return TextFieldTapRegion(
        child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerUp,
      child: SizedBox(
        width: _hitSize,
        height: _hitSize,
        child: Center(
          // A ripple while the mic is the next step: my turn, nothing to
          // wait for (follows the verse and the crowd, like the pill).
          child: ValueListenableBuilder<int>(
            valueListenable: groupCubit.duelTick,
            builder: (context, _, __) => NextStepGlow(
              active: _mode == _Mode.idle && !comment && _blockReason() == null,
              diameter: _buttonSize,
              color: primaryColor,
              child: _buttonVisual(
                  holding: holding,
                  busy: busy,
                  showSend: showSend,
                  enabled: enabled,
                  offset: Offset(dx, dy)),
            ),
          ),
        ),
      ),
    ));
  }

  Widget _buttonVisual({
    required bool holding,
    required bool busy,
    required bool showSend,
    required bool enabled,
    required Offset offset,
  }) {
    final dx = offset.dx;
    final dy = offset.dy;
    return Transform.translate(
      offset: Offset(dx, dy),
      child: AnimatedScale(
        scale: holding ? 1.45 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: _buttonSize,
          height: _buttonSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled
                ? Color.lerp(primaryColor, Colors.red, _cancelProgress)
                : Colors.white,
            border: enabled
                ? null
                : Border.all(color: primaryColor.withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: busy
                ? const SizedBox(
                    key: ValueKey('busy'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: Colors.white),
                  )
                : Icon(
                    showSend ? Icons.send_rounded : Icons.mic_rounded,
                    key: ValueKey(showSend ? 'send' : 'mic'),
                    color:
                        enabled ? Colors.white : primaryColor.withOpacity(0.4),
                    size: 24,
                    // send arrow should point "forward" for the language
                    textDirection: Directionality.of(context),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Bar waveform.
///
/// * [live]: newest bars stay on the trailing edge and the shape grows.
/// * otherwise the whole clip is stretched to the width; bars before
///   [progress] use the primary colour and an optional playhead is drawn.
class _Waveform extends StatelessWidget {
  final List<double> samples;
  final double progress;
  final bool live;
  final bool showPlayhead;

  const _Waveform({
    required this.samples,
    this.progress = 0,
    this.live = false,
    this.showPlayhead = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _WaveformPainter(
        samples: List.of(samples),
        progress: progress,
        live: live,
        showPlayhead: showPlayhead,
        rtl: Directionality.of(context) == TextDirection.rtl,
        playedColor: live ? Colors.red.withOpacity(0.75) : primaryColor,
        idleColor: secondaryGrayColor.withOpacity(0.45),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> samples;
  final double progress;
  final bool live;
  final bool showPlayhead;
  final bool rtl;
  final Color playedColor;
  final Color idleColor;

  _WaveformPainter({
    required this.samples,
    required this.progress,
    required this.live,
    required this.showPlayhead,
    required this.rtl,
    required this.playedColor,
    required this.idleColor,
  });

  static const double _barWidth = 3;
  static const double _gap = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final maxBars = (size.width / (_barWidth + _gap)).floor();
    if (maxBars <= 0) return;

    double xFor(int i) {
      final offset = i * (_barWidth + _gap) + _barWidth / 2;
      return rtl ? size.width - offset : offset;
    }

    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _barWidth;

    final List<double> bars;
    if (samples.isEmpty) {
      bars = List.filled(live ? 0 : maxBars, 0.08);
    } else if (live) {
      bars = samples.length > maxBars
          ? samples.sublist(samples.length - maxBars)
          : samples;
    } else {
      // resample the whole clip to exactly maxBars, keeping peaks
      bars = List.generate(maxBars, (i) {
        final start = (i * samples.length / maxBars).floor();
        final end =
            math.max(start + 1, ((i + 1) * samples.length / maxBars).floor());
        return samples
            .sublist(start, math.min(end, samples.length))
            .reduce(math.max);
      });
    }

    for (var i = 0; i < bars.length; i++) {
      final h = math.max(3.0, bars[i] * size.height);
      paint.color =
          live || (i + 0.5) / bars.length <= progress ? playedColor : idleColor;
      final x = xFor(i);
      canvas.drawLine(Offset(x, (size.height - h) / 2),
          Offset(x, (size.height + h) / 2), paint);
    }

    if (showPlayhead && !live) {
      final px =
          rtl ? size.width - progress * size.width : progress * size.width;
      canvas.drawCircle(
        Offset(px.clamp(5.0, size.width - 5.0), size.height / 2),
        5.5,
        Paint()..color = playedColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter old) =>
      old.progress != progress ||
      old.samples.length != samples.length ||
      old.live != live ||
      old.rtl != rtl;
}

/// Calls [onHeight] after layout whenever [child]'s height changes.
class _ReportHeight extends SingleChildRenderObjectWidget {
  final ValueChanged<double> onHeight;

  const _ReportHeight({required this.onHeight, required Widget child})
      : super(child: child);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportHeight(onHeight);

  @override
  void updateRenderObject(
      BuildContext context, _RenderReportHeight renderObject) {
    renderObject.onHeight = onHeight;
  }
}

class _RenderReportHeight extends RenderProxyBox {
  ValueChanged<double> onHeight;
  double? _reported;

  _RenderReportHeight(this.onHeight);

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _reported) return;
    _reported = height;
    // Not during layout: listeners rebuild widgets.
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}

/// The poet's own picture at the start of the mic bar, in a ring: gold and
/// glowing while it's their turn, white otherwise.
class _MyFace extends StatelessWidget {
  const _MyFace({required this.imageUrl, required this.active});

  final String? imageUrl;
  final bool active;

  static const double _size = 44;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: primaryColor,
      child: const Icon(Icons.person_rounded, color: Colors.white, size: 24),
    );
    final url = imageUrl;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: _size,
      height: _size,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xffFFE9A8), Color(0xffC9A04A)])
            : null,
        color: active ? null : Colors.white,
        boxShadow: [
          BoxShadow(
            color: active
                ? const Color(0xffF2D27E).withOpacity(0.6)
                : Colors.black.withOpacity(0.15),
            blurRadius: active ? 12 : 6,
            offset: active ? Offset.zero : const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: url == null || url.isEmpty
            ? placeholder
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, __) => placeholder,
                errorWidget: (_, __, ___) => placeholder),
      ),
    );
  }
}
