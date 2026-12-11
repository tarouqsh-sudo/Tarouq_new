import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/utils/crowd_mix.dart';

class VoicePlayer extends StatefulWidget {
  const VoicePlayer({super.key});

  @override
  State<VoicePlayer> createState() => VoicePlayerState();
}

class VoicePlayerState extends State<VoicePlayer> {
  // Add user ID field
  int? _currentUserId;
  String? _previousAudienceUrl;
  bool _wasPlayingAudience = false;
  late final GroupCubit _groupCubit;
  StreamSubscription? _voiceStreamSub;
  bool _isPlaying = false;
  String? _originalUrl;
  String? _audienceUrl;
  Timer? _repeatTimer;
  double _audienceSpeed = 1.0;

  /// The verse being played; the crowd track for it arrives separately.
  String? _currentAudioId;

  /// The verse finished (or the sender skipped it) and the crowd track
  /// hasn't arrived yet.
  bool _waitingForCrowd = false;
  Timer? _crowdTimeout;

  /// The server said the current verse gets no crowd track
  /// (receive:audience-audio-failed), possibly while the verse still played.
  bool _crowdFailed = false;

  /// How many times the current verse's crowd plays, and the silence between
  /// passes (change 28: receive:audience-audio, group:state.nowPlaying). The
  /// defaults stand in until the server sends them.
  static const _defaultRepeatCount = 2;
  static const _defaultRepeatGap = Duration(milliseconds: 500);
  int _repeatCount = _defaultRepeatCount;
  Duration _repeatGap = _defaultRepeatGap;

  /// 43a: `repeatCount: 0`, the server's default: the crowd loops until the
  /// next verse arrives (or a stop: a موال, the duel stopped or finished,
  /// leaving the duel). A count of 1 or more still means that many passes.
  static const _untilStopped = -1;

  /// Passes of the current crowd not played yet (one cut short counts as not
  /// played), and those of the crowd a mawal cut: they play after it. A
  /// looping crowd has [_untilStopped]; one a موال cut isn't picked up.
  int _passesLeft = 0;
  int _previousPassesLeft = 0;

  /// Bumped whenever a crowd starts or stops: a pass loop that sees another
  /// value was cut.
  int _crowdRun = 0;

  /// A new verse fades the crowd out this fast (change 28).
  static const _newVerseFade = Duration(milliseconds: 300);

  /// Mawals from other poets waiting their turn on this phone: they came
  /// while a verse or another موال played, and play in order when that
  /// ends, before the crowd. A new verse or a record press drops them.
  final List<String> _mawalQueue = [];

  /// A موال (or a run of queued ones) is playing on this phone.
  bool _mawalPlaying = false;
  StreamSubscription<String?>? _verseComingSub;

  /// What the stage shows and plays of the crowd: chant and claps.
  CrowdMix get _mix => _groupCubit.crowdMix;

  /// When the verse ended: the row claps from then on, alone until the
  /// chant joins.
  DateTime? _verseEndedAt;
  Timer? _clapsTail;

  /// With no chant (its track failed), the row claps this long after the
  /// verse.
  static const _clapsAloneFor = Duration(seconds: 8);

  /// The current verse's crowd track, loaded while the verse plays so the
  /// chant starts the moment it ends; completes with whether it loaded.
  String? _preloadedUrl;
  Future<bool>? _preloading;

  /// The coming verse's file, loading on receive:audio while the خلوها cue
  /// plays (33), so the verse starts when the cue ends; completes with
  /// whether it loaded. Kept when the verse then arrives to play.
  String? _verseLoadingUrl;
  Future<bool>? _verseLoading;
  DateTime? _verseLoadingSince;

  /// Back in a duel during the cue: the verse starts with the room when
  /// the cue ends (33).
  Timer? _verseStart;

  /// The chant follows CrowdMix.chantVolume with a fade this long, or a
  /// quick one when this phone mutes or unmutes the crowd.
  static const _chantFadeTime = Duration(seconds: 2);
  static const _muteFadeTime = Duration(milliseconds: 300);
  Timer? _chantFade;
  bool _wasMuted = false;

  bool _awayCheckPending = false;

  @override
  void initState() {
    super.initState();
    _groupCubit = context.read<GroupCubit>();
    _wasMuted = _mix.muted;
    _mix.addListener(_onMix);
    _groupCubit.duelTick.addListener(_checkNextPoetAway);
    _checkNextPoetAway();
    _verseComingSub = _groupCubit.verseComing.listen((_) => _cutCrowd());
    _groupCubit.audioPlayer = AudioPlayer();
    _groupCubit.audienceAudioPlayer = AudioPlayer();
    _groupCubit.mawalAudioPlayer = AudioPlayer();

    _currentUserId = _groupCubit.user.getUser()?.id;
    _audienceSpeed = _groupCubit.state.group?.audienceSpeed ?? 1.0;
    _listenToVoiceStream();
    _setupAudioPlayerListener();
  }

  void resetAllAudio() {
    _isPlaying = false;
    _groupCubit.versePlaying = false;
    _mawalQueue.clear();
    _mawalPlaying = false;
    _wasPlayingAudience = false;
    _previousAudienceUrl = null; // Reset here for complete reset
    _originalUrl = null;
    _audienceUrl = null;
    _groupCubit.audioPlayer.stop();
    _groupCubit.audienceAudioPlayer.stop();
    _groupCubit.mawalAudioPlayer.stop();
    _groupCubit.audioPlayer.setLoopMode(LoopMode.off);
    _groupCubit.audienceAudioPlayer.setLoopMode(LoopMode.off);
    _groupCubit.mawalAudioPlayer.setLoopMode(LoopMode.off);
    context.read<GroupCubit>().setAudioPlaying(false);
    _preloadedUrl = null;
    _preloading = null;
    _verseLoadingUrl = null;
    _verseLoading = null;
    _verseStart?.cancel();
    _crowdRun++;
    _passesLeft = 0;
    _previousPassesLeft = 0;
    _clapsTail?.cancel();
    _chantFade?.cancel();
    _mix.quiet();
    _repeatTimer?.cancel();
  }

  /// The crowd's passes and gap for this verse, from a message that may
  /// carry them (see [_repeatCount]).
  void _takeRepeat(Map<String, dynamic> data) {
    final count = int.tryParse(data['repeatCount']?.toString() ?? '');
    final gapMs = int.tryParse(data['repeatGapMs']?.toString() ?? '');
    _repeatCount = count == null || count < 0
        ? _defaultRepeatCount
        : count == 0
            ? _untilStopped // 43a
            : count;
    _repeatGap = gapMs != null && gapMs >= 0
        ? Duration(milliseconds: gapMs)
        : _defaultRepeatGap;
  }

  /// The chant's volume for the crowd's state now, before it plays.
  void _chantVolumeNow() {
    _chantFade?.cancel();
    _groupCubit.audienceAudioPlayer.setVolume(_mix.chantVolume);
  }

  /// Whether the poet whose turn it is has dropped off (CrowdMix
  /// .nextPoetAway): the crowd then waits for them, quietly. duelTick ticks
  /// before its event is applied, so look on the next frame.
  void _checkNextPoetAway() {
    if (_awayCheckPending) return;
    _awayCheckPending = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _awayCheckPending = false;
        if (!mounted) return;
        final id = _groupCubit.state.activePoetId;
        _mix.update(
            nextPoetAway: id != null &&
                id != _currentUserId &&
                (_groupCubit.getActivePoet(id)?.isAway ?? false));
      })
      ..ensureVisualUpdate();
  }

  /// A playing chant follows the crowd's state with a fade.
  void _onMix() {
    final muteChanged = _mix.muted != _wasMuted;
    _wasMuted = _mix.muted;
    if (_mix.chanting) {
      _fadeChantTo(
          _mix.chantVolume, muteChanged ? _muteFadeTime : _chantFadeTime);
    }
  }

  void _fadeChantTo(double target, Duration over) {
    _chantFade?.cancel(); // even when already there: it may head elsewhere
    final player = _groupCubit.audienceAudioPlayer;
    final from = player.volume;
    if ((from - target).abs() < 0.01) return;
    const step = Duration(milliseconds: 50);
    final steps = over.inMilliseconds ~/ step.inMilliseconds;
    var i = 0;
    _chantFade = Timer.periodic(step, (timer) {
      i++;
      player.setVolume(from + (target - from) * i / steps);
      if (i >= steps) timer.cancel();
    });
  }

  void _listenToVoiceStream() {
    _voiceStreamSub = _groupCubit.voiceStream.listen((data) {
      // Handle stop all audio
      if (data['stopAllAudio'] == true) {
        resetAllAudio();
        return;
      }

      // 33: receive:audio, the خلوها cue starts: load the verse meanwhile.
      if (data['preloadVerseUrl'] != null) {
        _preloadVerse(data['preloadVerseUrl']);
        return;
      }

      // 33 rule 6: this phone pressed record.
      if (data['muteCrowd'] == true) {
        _muteCrowd();
        return;
      }

      // 43a: a موال came, or the duel stopped or finished.
      if (data['stopCrowd'] != null) {
        _stopCrowd(forMawal: data['stopCrowd'] == 'mawal');
        return;
      }

      // Handle restart current audience
      if (data['restartCurrentAudience'] == true) {
        if (_isPlaying && _audienceUrl != null) {
          _restartCurrentAudience();
        }
        return;
      }

      // Handle replay previous audience
      if (data['replayPreviousAudience'] == true) {
        final isCurrentPoet = data['currentPoetId'] == _currentUserId;
        if (isCurrentPoet && _previousAudienceUrl != null) {
          _playPreviousAudienceOnly();
        }
        return;
      }

      // Handle stop audience
      if (data['stopAudience'] == true) {
        if (_isPlaying && _audienceUrl != null) {
          _previousAudienceUrl = _audienceUrl;
          _previousPassesLeft = _passesLeft;
          _wasPlayingAudience = true;
        }
        stopPlaying();
        return;
      }

      if (data['localMawal'] == true) {
        final isUploadingPoet = data['currentPoetId'] == _currentUserId;

        if (isUploadingPoet && _wasPlayingAudience) {
          _playPreviousAudienceOnly();
        }
        return;
      }

      if (data['mawalUrl'] != null) {
        // A موال never cuts a verse or another موال (any poet can sing one,
        // any time): it waits its turn, and the crowd comes after.
        if (_groupCubit.versePlaying || _mawalPlaying) {
          _mawalQueue.add(data['mawalUrl']);
          return;
        }
        if (_isPlaying && _audienceUrl != null) {
          _previousAudienceUrl = _audienceUrl;
          _previousPassesLeft = _passesLeft;
          _wasPlayingAudience = true;
        }

        stopPlaying();
        _originalUrl = data['mawalUrl'];
        _isPlaying = true;
        _playMawalSequence();
        return;
      }

      // The crowd track of a verse, a few seconds after the verse itself.
      if (data['crowdReady'] == true) {
        if (data['audioId'] != _currentAudioId) return; // an old verse
        _audienceUrl = data['audienceAudioUrl'];
        _takeRepeat(data);
        if (_waitingForCrowd && _isPlaying) {
          _playCrowd(_audienceUrl!, _repeatCount);
        } else {
          _preloadCrowd(); // the verse still plays
        }
        return;
      }
      if (data['crowdFailed'] == true) {
        if (data['audioId'] == _currentAudioId) {
          // Remembered: when it comes during the verse, the verse's end
          // must not wait for a crowd track.
          _crowdFailed = true;
          _crowdUnavailable();
        }
        return;
      }

      // Back in a duel (group:state): pick up the verse where it is now.
      if (data['resumeNowPlaying'] == true) {
        if (data['force'] != true &&
            data['audioId'] == _currentAudioId &&
            _isPlaying) {
          return;
        }
        stopPlaying();
        _currentAudioId = data['audioId'];
        _audienceUrl = data['audienceAudioUrl'];
        _takeRepeat(data);
        _passesLeft = _repeatCount;
        _crowdFailed = false;
        final position = Duration(milliseconds: data['positionMs'] ?? 0);
        final duration = Duration(milliseconds: data['durationMs'] ?? 0);
        // The singer's own verse too (33): everyone hears the server's file.
        final verseLeft = position < duration;
        // After a rejoin a verse still playing is picked up, and its crowd
        // follows it. One that ended: a crowd of N passes under way doesn't
        // resume (change 28), but a looping one starts again from the top
        // (43a), unless a موال stopped it or this phone muted or dismissed
        // it. The repeat button (force) replays it all.
        if (!verseLeft && data['force'] != true) {
          final url = _audienceUrl;
          if (_repeatCount == _untilStopped &&
              url != null &&
              !_groupCubit.isCrowdMutedFor(_currentAudioId) &&
              !_groupCubit.isCrowdStoppedFor(_currentAudioId)) {
            debugPrint('👏 [Crowd] back in the duel: the loop starts again');
            _isPlaying = true;
            _verseEndedAt = DateTime.now();
            _playCrowd(url, _untilStopped);
          }
          return;
        }
        _originalUrl = verseLeft ? data['originalFileUrl'] : null;
        _isPlaying = true;
        if (verseLeft && position.isNegative) {
          // Back during the cue: the room starts the verse when it ends.
          // Load it now and start then, from the beginning (33).
          final url = _originalUrl!;
          _groupCubit.versePlaying = true; // no mic over the coming verse
          _groupCubit.setAudioPlaying(true);
          _preloadVerse(url);
          debugPrint('🎵 [Verse] back during the cue: starts in '
              '${-position.inMilliseconds} ms');
          _verseStart?.cancel();
          _verseStart = Timer(-position, () {
            if (_isPlaying && _originalUrl == url) _playAudioSequence();
          });
          return;
        }
        _playAudioSequence(from: verseLeft ? position : Duration.zero);
        return;
      }

      // Handle regular audio: play the verse now, the crowd when it's ready.
      if (data.containsKey('originalFileUrl')) {
        // Not the file that loaded during the cue: it plays now.
        stopPlaying(keepVerse: data['originalFileUrl']);
        _currentAudioId = data['audioId'];
        _originalUrl = data['originalFileUrl'];
        // The cubit fills in a crowd result that came during the خلوها
        // flash, before this verse reached the player.
        _audienceUrl = data['audienceAudioUrl'];
        _takeRepeat(data);
        _passesLeft = _repeatCount;
        _crowdFailed = data['noCrowd'] == true;
        _isPlaying = true;
        _playAudioSequence();
        _previousAudienceUrl = null; // Reset only for new audience
        _previousPassesLeft = 0;
        _wasPlayingAudience = false;
      }
    });
  }

  /// Plays a verse's crowd track: [passes] times (change 28), or over and
  /// over until the next verse or a stop with [_untilStopped] (43a), with
  /// [_repeatGap] of silence between passes. A crowd of N passes then stops
  /// and frees the turn. The row claps from the verse's end on, and the
  /// chant joins once its track is loaded.
  Future<void> _playCrowd(String url, int passes) async {
    _waitingForCrowd = false;
    _crowdTimeout?.cancel();
    if (passes == 0 || !_isPlaying) return;
    // Muted on this phone by a record press (33 rule 6).
    if (_groupCubit.isCrowdMutedFor(_currentAudioId)) return;
    // 43a: a موال stopped this verse's looping crowd for good.
    if (passes == _untilStopped &&
        _groupCubit.isCrowdStoppedFor(_currentAudioId)) {
      _crowdDone();
      return;
    }
    final run = ++_crowdRun;
    _passesLeft = passes;
    var pass = 0;
    final preloaded = _preloadedUrl == url ? _preloading : null;
    _preloadedUrl = null;
    _preloading = null;
    final player = _groupCubit.audienceAudioPlayer;
    try {
      _groupCubit.setAudioPlaying(true);
      _mix.update(clapping: true, chantLoading: true);
      if (!(await preloaded ?? false)) await player.setUrl(url);
      // خلوها or the next verse while it loaded.
      if (run != _crowdRun || !_isPlaying) return;
      await player.setLoopMode(LoopMode.off);
      await player.setSpeed(_audienceSpeed);
      _clapsTail?.cancel();
      while (true) {
        await player.seek(Duration.zero);
        if (run != _crowdRun) return;
        _chantVolumeNow();
        _mix.update(chanting: true, clapping: true, chantLoading: false);
        pass++;
        debugPrint('👏 [Crowd] pass $pass '
            '${passes == _untilStopped ? '(loops until the next verse)' : 'of $passes'}');
        // After a pass the player still "plays": the seek restarted it.
        player.play().ignore();
        await player.playerStateStream.skip(1).firstWhere((s) =>
            run != _crowdRun || s.processingState == ProcessingState.completed);
        if (run != _crowdRun) return;
        // 28: N passes, then stop. 43a: on until the next verse or a stop.
        if (_passesLeft > 0 && --_passesLeft == 0) break;
        // Silence between passes; the row claps on.
        await Future.delayed(_repeatGap);
        if (run != _crowdRun) return;
      }
      _crowdDone();
    } catch (e) {
      if (run != _crowdRun || !_isPlaying) return; // stopped meanwhile
      debugPrint('❌ Error playing the crowd track: $e');
      // As if it failed: the turn is free, the row claps a little longer.
      _waitingForCrowd = true;
      _crowdUnavailable();
    }
  }

  /// A new verse is on its way (receive:audio, before the خلوها cue): the
  /// crowd fades out at once instead of running on until the verse plays
  /// (change 28). The turn stays busy (the cubit's): the verse comes next.
  void _cutCrowd() {
    if (!_mix.chanting && !_mix.clapping && !_mix.chantLoading) return;
    final run = ++_crowdRun;
    _waitingForCrowd = false;
    _crowdTimeout?.cancel();
    _clapsTail?.cancel();
    _fadeChantTo(0, _newVerseFade);
    Timer(_newVerseFade, () {
      if (run == _crowdRun) _groupCubit.audienceAudioPlayer.pause();
    });
    _mix.update(chanting: false, clapping: false, chantLoading: false);
  }

  /// 43a: the crowd stops for good: a موال came (a looping crowd only; a
  /// crowd of N passes picks up after the موال, change 28), or the duel
  /// stopped or finished. It fades out like for a new verse, and the turn is
  /// free. A verse or a موال still playing goes on; a looping crowd that
  /// hasn't started yet won't (the cubit remembers the موال).
  void _stopCrowd({required bool forMawal}) {
    if (!_isPlaying || _groupCubit.versePlaying || _mawalPlaying) return;
    if (forMawal && _passesLeft != _untilStopped) return;
    final run = ++_crowdRun;
    _isPlaying = false;
    _waitingForCrowd = false;
    _passesLeft = 0;
    _previousPassesLeft = 0;
    _previousAudienceUrl = null;
    _wasPlayingAudience = false;
    _crowdTimeout?.cancel();
    _clapsTail?.cancel();
    _fadeChantTo(0, _newVerseFade);
    Timer(_newVerseFade, () {
      if (run == _crowdRun) _groupCubit.audienceAudioPlayer.pause();
    });
    _mix.quiet();
    _groupCubit.setAudioPlaying(false);
    debugPrint('👏 [Crowd] stopped for good '
        '(${forMawal ? 'a موال' : 'the duel stopped'})');
  }

  /// 33 rule 6: this phone pressed record (a verse or a موال). The crowd
  /// fades out here only, and isn't resumed for this verse, not after a
  /// موال either; a verse or another poet's موال still playing stops at
  /// once. The turn is free for the mic. The other phones keep playing.
  void _muteCrowd() {
    final run = ++_crowdRun;
    if (_groupCubit.versePlaying) {
      _groupCubit.audioPlayer.stop();
      _groupCubit.versePlaying = false;
      // A verse loading during its cue is let go too (33).
      _verseLoadingUrl = null;
      _verseLoading = null;
      _verseStart?.cancel();
    }
    _groupCubit.mawalAudioPlayer.stop();
    _mawalQueue.clear();
    _mawalPlaying = false;
    _isPlaying = false;
    _waitingForCrowd = false;
    _passesLeft = 0;
    _wasPlayingAudience = false;
    _previousAudienceUrl = null;
    _previousPassesLeft = 0;
    _crowdTimeout?.cancel();
    _clapsTail?.cancel();
    _fadeChantTo(0, _newVerseFade);
    Timer(_newVerseFade, () {
      if (run == _crowdRun) _groupCubit.audienceAudioPlayer.pause();
    });
    _mix.quiet();
    _groupCubit.setAudioPlaying(false);
  }

  /// Plays one موال and returns when it ends or is cut (a new verse, a
  /// record press, خلوها stop the player); a cut one never resumes later.
  Future<void> _playOneMawal(String url) async {
    final run = _crowdRun;
    final player = _groupCubit.mawalAudioPlayer;
    try {
      await player.setLoopMode(LoopMode.off);
      await player.setUrl(url);
      if (run != _crowdRun || !_isPlaying) return;
      player.play().ignore();
      await player.playerStateStream.firstWhere((s) =>
          run != _crowdRun ||
          s.processingState == ProcessingState.completed ||
          s.processingState == ProcessingState.idle);
    } catch (e) {
      debugPrint('❌ Error playing a موال: $e');
    }
  }

  /// Plays the mawals waiting in [_mawalQueue], in order. False when cut.
  Future<bool> _playQueuedMawals() async {
    final run = _crowdRun;
    _mawalPlaying = true;
    while (_mawalQueue.isNotEmpty) {
      await _playOneMawal(_mawalQueue.removeAt(0));
      if (run != _crowdRun || !_isPlaying) return false;
    }
    _mawalPlaying = false;
    return true;
  }

  /// The last pass ended: the crowd is over, and the next poet may record
  /// without خلوها.
  void _crowdDone() {
    _passesLeft = 0;
    _isPlaying = false;
    _groupCubit.setAudioPlaying(false);
    _mix.quiet();
  }

  /// No crowd for this verse (failed, or never came): the turn is free,
  /// and the row claps a few seconds more.
  void _crowdUnavailable() {
    _crowdTimeout?.cancel();
    if (!_waitingForCrowd) {
      _audienceUrl = null;
      return;
    }
    _waitingForCrowd = false;
    _isPlaying = false;
    _groupCubit.setAudioPlaying(false);
    _mix.update(chanting: false, chantLoading: false);
    _endClapsSoon();
  }

  /// With no chant coming, the row claps on until [_clapsAloneFor] after the
  /// verse, then stops. Not on the phone whose turn it is: it may record
  /// now, and the mic would take the claps in.
  void _endClapsSoon() {
    _clapsTail?.cancel();
    final endedAt = _verseEndedAt;
    final left = endedAt == null
        ? Duration.zero
        : _clapsAloneFor - DateTime.now().difference(endedAt);
    final myTurn = _groupCubit.state.activePoetId == _currentUserId;
    if (myTurn || left <= Duration.zero) {
      _mix.update(clapping: false);
      return;
    }
    _mix.update(clapping: true);
    _clapsTail = Timer(left, () => _mix.update(clapping: false));
  }

  /// Starts loading the coming verse (see [_verseLoadingUrl]).
  void _preloadVerse(String url) {
    if (url == _verseLoadingUrl) return;
    _verseLoadingUrl = url;
    final since = _verseLoadingSince = DateTime.now();
    debugPrint('🎵 [Verse] loading during the cue');
    _verseLoading = _groupCubit.audioPlayer.setUrl(url).then((_) {
      debugPrint('🎵 [Verse] loaded in '
          '${DateTime.now().difference(since).inMilliseconds} ms');
      return true;
    }, onError: (Object e) {
      debugPrint('❌ Verse preload failed: $e');
      return false;
    });
  }

  /// Loads the crowd track while the verse plays (see [_preloadedUrl]).
  void _preloadCrowd() {
    final url = _audienceUrl;
    if (url == null || url == _preloadedUrl || !_isPlaying) return;
    _preloadedUrl = url;
    _preloading = _groupCubit.audienceAudioPlayer.setUrl(url).then(
      (_) => true,
      onError: (Object e) {
        debugPrint('❌ Crowd preload failed: $e');
        return false;
      },
    );
  }

  Future<void> _updateAudioSpeed() async {
    log('Updating audience speed to: ${_groupCubit.state.group?.audienceSpeed}');
    final newSpeed = _groupCubit.state.group?.audienceSpeed ?? 1.5;
    _audienceSpeed = newSpeed;
    await _groupCubit.audienceAudioPlayer.setSpeed(_audienceSpeed);
  }

  /// The crowd that a mawal (or the poet's own خلوها) cut: the passes it had
  /// left (change 28), none once it had played them all.
  Future<void> _playPreviousAudienceOnly() async {
    final url = _previousAudienceUrl;
    if (!_wasPlayingAudience || url == null || _previousPassesLeft <= 0) {
      return;
    }
    if (_groupCubit.isCrowdMutedFor(_currentAudioId)) return; // 33 rule 6
    _isPlaying = true;
    _audienceUrl = url;
    await _playCrowd(url, _previousPassesLeft);
  }

  /// [keepVerse]: the verse about to play. When it's the file loading since
  /// the خلوها cue (33), its player isn't stopped: that would throw the
  /// load away.
  void stopPlaying({String? keepVerse}) {
    _isPlaying = false;
    _groupCubit.versePlaying = false;
    _mawalQueue.clear();
    _mawalPlaying = false;
    _waitingForCrowd = false;
    _crowdRun++;
    _crowdTimeout?.cancel();
    _verseStart?.cancel();
    if (keepVerse == null || keepVerse != _verseLoadingUrl) {
      _groupCubit.audioPlayer.stop();
      _verseLoadingUrl = null;
      _verseLoading = null;
    }
    _groupCubit.audienceAudioPlayer.stop();
    _groupCubit.mawalAudioPlayer.stop();
    _groupCubit.audioPlayer.setLoopMode(LoopMode.off);
    _groupCubit.audienceAudioPlayer.setLoopMode(LoopMode.off);
    _groupCubit.mawalAudioPlayer.setLoopMode(LoopMode.off);
    if (_audienceUrl != null && !_wasPlayingAudience) {
      _previousAudienceUrl = _audienceUrl;
      _previousPassesLeft = _passesLeft;
      _wasPlayingAudience = true;
    }
    _originalUrl = null;
    _audienceUrl = null;
    _preloadedUrl = null; // stop() let go of it
    _preloading = null;
    _groupCubit.setAudioPlaying(false);
    _clapsTail?.cancel();
    _chantFade?.cancel();
    _mix.quiet();
  }

  void _setupAudioPlayerListener() {
    // The sequence itself is driven by _playAudioSequence. This only logs a
    // verse that stops to load more data while playing (a stall, 33).
    var stalled = false;
    _groupCubit.audioPlayer.playerStateStream.listen((state) {
      final nowStalled = state.playing &&
          (state.processingState == ProcessingState.buffering ||
              state.processingState == ProcessingState.loading);
      if (nowStalled == stalled) return;
      stalled = nowStalled;
      debugPrint(nowStalled ? '🎵 [Verse] stalled' : '🎵 [Verse] playing on');
    });

    _groupCubit.mawalAudioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        // Handle mawal completion if necessary
      }
    });
  }

  Future<void> _playMawalSequence() async {
    if (!_isPlaying) return;
    final run = _crowdRun;

    try {
      context.read<GroupCubit>().setAudioPlaying(true);
      _mix.quiet();

      _mawalPlaying = true;
      await _playOneMawal(_originalUrl!);
      // Cut meanwhile (a new verse, a record press, خلوها): that took over.
      if (run != _crowdRun || !_isPlaying) return;
      // Mawals that came while it played, in order.
      if (!await _playQueuedMawals()) return;

      // Then what the mawal cut of the crowd: the passes it had left
      // (change 28).
      final previous = _previousAudienceUrl;
      if (previous != null && _previousPassesLeft > 0) {
        _audienceUrl = previous;
        await _playCrowd(previous, _previousPassesLeft);
      } else {
        // No crowd to pick up (none, or all its passes played): the turn
        // is free, so خلوها doesn't stay up after another poet's موال.
        _isPlaying = false;
        _groupCubit.setAudioPlaying(false);
      }
    } catch (e) {
      debugPrint('❌ Error in mawal sequence: $e');
      _isPlaying = false;
      _mix.quiet();
    }
  }

  Future<void> _playAudioSequence({Duration from = Duration.zero}) async {
    if (!_isPlaying) return;

    try {
      context.read<GroupCubit>().setAudioPlaying(true);
      if (_originalUrl != null) {
        // The verse counts as playing from here, loading included (it can
        // take seconds): no verse can be recorded over it (33).
        _groupCubit.versePlaying = true;
        // Load the crowd track meanwhile, from now (the verse's own file can
        // take seconds): the chant follows the verse at once instead of
        // seconds later.
        _preloadCrowd();
        // Play original audio once (seek works: the server supports ranges).
        // Loaded since the cue (33), or from now; a phone that loads late
        // still plays the verse from its start.
        final preloaded =
            _verseLoadingUrl == _originalUrl ? _verseLoading : null;
        final loadingSince =
            (preloaded != null ? _verseLoadingSince : null) ?? DateTime.now();
        _verseLoadingUrl = null;
        _verseLoading = null;
        final loadStart = DateTime.now();
        if (!(await preloaded ?? false)) {
          await _groupCubit.audioPlayer.setUrl(_originalUrl!);
        }
        await _groupCubit.audioPlayer.setLoopMode(LoopMode.off);
        var start = from;
        if (from > Duration.zero) {
          // Back mid-verse: the room went on while this loaded.
          start += DateTime.now().difference(loadStart);
          final length = _groupCubit.audioPlayer.duration;
          if (length != null && start >= length) {
            // It ended meanwhile: no verse, and no crowd either (33).
            debugPrint('🎵 [Verse] ended while loading, skipped');
            _isPlaying = false;
            _groupCubit.versePlaying = false;
            _groupCubit.setAudioPlaying(false);
            return;
          }
          await _groupCubit.audioPlayer.seek(start);
        }
        debugPrint('🎵 [Verse] plays from ${start.inMilliseconds} ms, '
            '${DateTime.now().difference(loadingSince).inMilliseconds} ms '
            'after loading began');
        await _groupCubit.audioPlayer.play();

        // Wait for completion
        await _groupCubit.audioPlayer.playerStateStream.firstWhere(
            (state) => state.processingState == ProcessingState.completed);
      }
      // From here only the crowd plays: a record press may mute it (33).
      _groupCubit.versePlaying = false;
      if (!_isPlaying) return;

      // Mawals that came during the verse play now, in order, before the
      // crowd.
      if (!await _playQueuedMawals()) return;

      // Then the crowd, now or as soon as receive:audience-audio comes. The
      // row starts clapping as the verse ends, and the chant joins it.
      _verseEndedAt = DateTime.now();
      if (_audienceUrl != null) {
        await _playCrowd(_audienceUrl!, _repeatCount);
      } else if (_crowdFailed) {
        // The server already said there's no crowd: free the turn now.
        _waitingForCrowd = true;
        _crowdUnavailable();
      } else {
        _waitingForCrowd = true;
        _mix.update(clapping: true, chantLoading: true);
        _crowdTimeout?.cancel();
        // The server gives up on the crowd after 20 s.
        _crowdTimeout = Timer(const Duration(seconds: 25), _crowdUnavailable);
      }
    } catch (e) {
      debugPrint('❌ Error in audio sequence: $e');
      _isPlaying = false;
      _groupCubit.versePlaying = false;
      _mix.quiet();
    }
  }

  Future<void> _restartCurrentAudience() async {
    try {
      _chantVolumeNow();
      _mix.update(chanting: true, clapping: true, chantLoading: false);
      await _groupCubit.audienceAudioPlayer.seek(Duration.zero);
      await _groupCubit.audienceAudioPlayer.setSpeed(_audienceSpeed);
      await _groupCubit.audienceAudioPlayer.play();
    } catch (e) {
      debugPrint('❌ Error restarting audience: $e');
    }
  }

  @override
  void dispose() {
    stopPlaying();
    _mix.removeListener(_onMix);
    _groupCubit.duelTick.removeListener(_checkNextPoetAway);
    _mix.update(nextPoetAway: false); // this duel's, not the next screen's
    _verseComingSub?.cancel();
    _voiceStreamSub?.cancel();
    _crowdTimeout?.cancel();
    _clapsTail?.cancel();
    _chantFade?.cancel();
    _groupCubit.audienceAudioPlayer.dispose();
    _groupCubit.mawalAudioPlayer.dispose();
    _groupCubit.audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GroupCubit, GroupState>(
      listener: (context, state) {
        if (state.group != null) {
          _updateAudioSpeed();
        }
      },
      child: const SizedBox.shrink(),
    );
  }

  bool get isAudioPlaying => _isPlaying;
}
