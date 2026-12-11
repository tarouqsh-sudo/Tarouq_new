import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/duel_intro.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

/// The moment the turn becomes mine: a vibration, a short tone and
/// "دورك الآن" on the stage for a few seconds, with what comes next under
/// it. "Becomes mine" is a new active poet, or the duel starting or resuming
/// on my turn. When the duel opens on my turn it waits for the intro card,
/// which already says who starts.
class YourTurnBanner extends StatefulWidget {
  const YourTurnBanner(
      {super.key, required this.crowdLooping, this.showCard = true});

  /// The crowd is chanting: خلوها comes next.
  final bool crowdLooping;

  /// The card on the stage. Off, only the buzz and the tone: the status
  /// bar and the mic bar already say it's my turn.
  final bool showCard;

  @override
  State<YourTurnBanner> createState() => _YourTurnBannerState();
}

class _YourTurnBannerState extends State<YourTurnBanner> {
  static const _tone = 'assets/voices/your_turn.wav';

  /// How long DuelIntroOverlay stays up.
  static const _introTime = Duration(seconds: 4);

  /// A start's intro event comes a moment after the duel's status (a
  /// stream, after the tick): wait this long before announcing.
  static const _settle = Duration(milliseconds: 400);
  static const _shownFor = Duration(milliseconds: 3500);
  static const _gold = Color(0xffF4D58D);

  late final GroupCubit _cubit = context.read<GroupCubit>();
  StreamSubscription<DuelIntro>? _introSubscription;
  DateTime? _introAt;
  Timer? _showTimer;
  Timer? _hideTimer;
  AudioPlayer? _tonePlayer;
  bool _visible = false;
  bool _wasMine = false;

  /// The buzz and the tone, once per turn of mine.
  bool _announced = false;
  bool _checkPending = false;

  @override
  void initState() {
    super.initState();
    _introSubscription = _cubit.introStream.listen((_) {
      _introAt = DateTime.now();
      // My turn, announced or about to be: after the intro card instead.
      if (_wasMine) {
        _hide();
        _schedule();
      }
    });
    // The group is updated in place: a start or resume on my turn changes
    // its status without a new active poet, and shows only on duelTick.
    _cubit.duelTick.addListener(_onTick);
    _onTick(); // already my turn when the stage opens
  }

  @override
  void dispose() {
    _cubit.duelTick.removeListener(_onTick);
    _introSubscription?.cancel();
    _showTimer?.cancel();
    _hideTimer?.cancel();
    _tonePlayer?.dispose();
    super.dispose();
  }

  bool get _mine {
    final state = _cubit.state;
    return state.activePoetId != null &&
        state.activePoetId == _cubit.currentUserId &&
        state.group?.status == GroupStatus.started;
  }

  /// duelTick ticks before its event is applied: look on the next frame.
  void _onTick() {
    if (_checkPending) return;
    _checkPending = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _checkPending = false;
        if (mounted) _check();
      })
      ..ensureVisualUpdate();
  }

  void _check() {
    final mine = _mine;
    if (mine == _wasMine) return;
    _wasMine = mine;
    _showTimer?.cancel();
    if (!mine) {
      _hide();
      return;
    }
    _announced = false;
    _schedule();
  }

  /// After the intro card if one is up, else after [_settle].
  void _schedule() {
    _showTimer?.cancel();
    final sinceIntro =
        _introAt == null ? null : DateTime.now().difference(_introAt!);
    final wait = sinceIntro != null && sinceIntro < _introTime
        ? _introTime - sinceIntro
        : _settle;
    _showTimer = Timer(wait, _show);
  }

  void _show() {
    if (!mounted || !_mine) return;
    if (!_announced) {
      _announced = true;
      debugPrint('🔔 your turn');
      HapticFeedback.heavyImpact();
      _playTone();
    }
    setState(() => _visible = true);
    _hideTimer?.cancel();
    _hideTimer = Timer(_shownFor, _hide);
  }

  void _hide() {
    _hideTimer?.cancel();
    if (mounted && _visible) setState(() => _visible = false);
  }

  Future<void> _playTone() async {
    try {
      final player = _tonePlayer ??= AudioPlayer();
      await player.setAsset(_tone);
      await player.play();
    } catch (e) {
      debugPrint('🔔 your-turn tone: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GroupCubit, GroupState>(
      listenWhen: (previous, current) =>
          previous.activePoetId != current.activePoetId,
      listener: (context, state) => _check(),
      child: IgnorePointer(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, -0.3), end: Offset.zero)
                  .animate(animation),
              child: child,
            ),
          ),
          child: _visible && widget.showCard
              ? _card()
              : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _card() {
    // Follows the verse and the crowd while it's up.
    return ValueListenableBuilder<int>(
      key: const ValueKey('your-turn'),
      valueListenable: _cubit.duelTick,
      builder: (context, _, __) {
        final String next;
        if (widget.crowdLooping) {
          next = 'اضغط «خلوها» ثم سجّل بيتك';
        } else if (_cubit.isAudioPlaying) {
          next = 'استمع، ثم اضغط «خلوها»';
        } else {
          next = 'اضغط مطولاً على المايك للتسجيل';
        }
        // Compact: it sits over the speaker, above خلوها and موال.
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _gold, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mic_rounded, color: _gold, size: 18),
                  const SizedBox(width: 6),
                  Texts.medium('دورك الآن',
                      style: Ts.bodyMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0,
                          height: 1.3)),
                ],
              ),
              Texts.xSmall(next,
                  style: Ts.bodySmall.copyWith(
                      color: _gold, fontSize: 11, letterSpacing: 0, height: 1.3)),
            ],
          ),
        );
      },
    );
  }
}
