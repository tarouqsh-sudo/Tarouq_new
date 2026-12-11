import 'package:tarouq/app/global/widgets/texts.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:developer';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gif_view/gif_view.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/group/widgets/your_turn_banner.dart';
import 'package:tarouq/app/features/group/local/carpet_seats.dart';
import 'package:tarouq/app/global/widgets/small_circle_button.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/app/features/group/utils/clap_track.dart';
import 'package:tarouq/core/database/boxes/preferences_box.dart';
import 'package:tarouq/core/utils/dependencies.dart';

class GroupPrimarySection extends StatefulWidget {
  final GroupModel group;
  final bool isGroupPoet;
  const GroupPrimarySection(
      {super.key, required this.group, required this.isGroupPoet});

  @override
  State<GroupPrimarySection> createState() => _GroupPrimarySectionState();
}

class _GroupPrimarySectionState extends State<GroupPrimarySection> {
  StreamSubscription? _voiceSubscription;
  int? _activePoetId;
  late final GroupCubit groupCubit;

  @override
  void initState() {
    super.initState();
    groupCubit = context.read<GroupCubit>();
    // The turn as known now; the voice stream follows its changes.
    _activePoetId = groupCubit.state.activePoetId;
    groupCubit.clappingPlayer.dispose();
    // Loaded now, so the first crowd loop's claps start at once too.
    groupCubit.clappingPlayer = ClapTrack()..load();
    // Before listening: no setState from initState.
    groupCubit.crowdMix
        .update(muted: getIt<PreferencesBox>().getDuelCrowdMuted());
    groupCubit.crowdMix.addListener(_onCrowdMix);
    _listenToVoiceStream();
    _initAudioPlayer();
  }

  Future<void> _initAudioPlayer() async {
    final applauseSpeed = widget.group.applauseSpeed ?? 1.0;
    await groupCubit.clappingPlayer.setSpeed(applauseSpeed);
  }

  @override
  void dispose() {
    _voiceSubscription?.cancel();
    groupCubit.crowdMix.removeListener(_onCrowdMix);
    groupCubit.clappingPlayer.dispose();

    super.dispose();
  }

  /// The claps follow the crowd (VoicePlayer's): in as the verse ends, out
  /// with خلوها, the next verse or the end of the chant, fading; slowly when
  /// the row waits for an away poet and the chant goes on. Not on a phone
  /// that mutes the crowd.
  void _onCrowdMix() {
    if (!mounted) return;
    final mix = groupCubit.crowdMix;
    if (mix.clapsAudible) {
      _initAudioPlayer();
      groupCubit.clappingPlayer.play();
    } else {
      groupCubit.clappingPlayer.stop(
          fade: mix.clapping && !mix.muted ? ClapTrack.slowFadeOut : null);
    }
    setState(() {}); // the clapping hands, خلوها's ring, the banner
  }

  void _listenToVoiceStream() {
    _voiceSubscription = context.read<GroupCubit>().voiceStream.listen((data) {
      // My موال is on its way: its button goes (one per duel).
      if (data['localMawal'] == true) {
        setState(() {});
        return;
      }
      if (GroupCubit.carriesTurn(data)) {
        setState(() {
          _activePoetId = data['poetId'] == null
              ? null
              : int.parse(data['poetId'].toString());
        });
      }
      // Everything stops: silent at once, no fade.
      if (data['stopAllAudio'] == true) groupCubit.clappingPlayer.cut();
    });
  }

  void _handleKhaloohaPress(BuildContext context) async {
    final groupCubit = context.read<GroupCubit>();
    if (groupCubit.isAudioPlaying) {
      groupCubit.stopAudiencePlayback();
      return;
    }
    groupCubit.skipOpeningMawal();
    AppSnackbars.showSnackBar(
        context, 'اضغط مطولاً على المايك لتسجيل البيت', primaryColor);
  }

  /// موال doesn't record by itself: it arms the mic bar, and the poet
  /// holds the mic to sing it (with the usual preview, delete and send).
  /// Pressed again, it's off.
  void _handleMawalPress(BuildContext context) {
    final cubit = context.read<GroupCubit>();
    if (cubit.myMawalUsed) {
      AppSnackbars.showSnackBar(
          context, 'موال واحد في كل دور', primaryColor);
      return;
    }
    final armed = !cubit.mawalArmed.value;
    cubit.mawalArmed.value = armed;
    if (armed) {
      AppSnackbars.showSnackBar(
          context, 'اضغط مطولاً على المايك لتسجيل الموال', primaryColor);
    }
  }

  Future<void> _updateAudioSpeed() async {
    log('Updating clapping speed to: ${widget.group.applauseSpeed}');
    final groupCubit = context.read<GroupCubit>();
    final applauseSpeed = widget.group.applauseSpeed ?? 1.0;
    await groupCubit.clappingPlayer.setSpeed(applauseSpeed);
  }

  @override
  Widget build(BuildContext context) {
    final groupCubit = context.read<GroupCubit>();
    final bool isPaidTheme = widget.group.theme!.isPaid;
    final bool canRecord = _activePoetId != null &&
        groupCubit.canRecordInCurrentTurn(_activePoetId!);

    return BlocListener<GroupCubit, GroupState>(
      listener: (context, state) {
        if (state.group?.applauseSpeed != null) {
          _updateAudioSpeed();
        }
      },
      // Fills the stage slot PoetsListSection gives it, under the seats.
      child: SizedBox.expand(
        child: Container(
          width: 100.w,
          // The clapping hands are never taller than the stage.
          child: LayoutBuilder(builder: (context, box) {
            final hands = math.min(220.0, box.maxHeight);
            // The carpet flat at its own size, as before the revamp, made
            // smaller only to fit the stage. The poets sit along its top.
            final (natW, natH) = isPaidTheme ? (450.0, 470.0) : (448.0, 460.0);
            final fit = math.min(
                1.0, math.min(box.maxWidth / natW, box.maxHeight / natH));
            final carpetW = natW * fit, carpetH = natH * fit;
            final carpetTop = (box.maxHeight - carpetH) / 2;
            return Stack(
              alignment: Alignment.center,
              fit: StackFit.loose,
              children: [
                // Between the clapping hands.
                Image.asset(
                  isPaidTheme ? AppAssets.premiumCarpet : AppAssets.carpet,
                  width: carpetW,
                  height: carpetH,
                ),
                // The poets' seats along the carpet's top edge.
                Positioned(
                  top: carpetTop + carpetH * 0.05,
                  child: CarpetSeats(
                      group: widget.group, width: carpetW * 0.9),
                ),
                if (!widget.group.isFinishedPool &&
                    groupCubit.poolStartAt != null &&
                    widget.group.status != GroupStatus.started)
                  Positioned(
                    // Under the seats.
                    bottom: carpetTop + 8,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 3.w, vertical: 0.8.h),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Texts.xSmall(
                          'اكتمل الشعراء، تبدأ المحاورة تلقائياً',
                          color: Colors.white),
                    ),
                  ),
                // The crowd's hands on both sides.
                groupCubit.crowdMix.clapsOn
                    ? Positioned(
                        right: 0,
                        child: FadeInRight(
                          child: Opacity(
                              opacity: 0.9,
                              child: GifView.asset(
                                'assets/gif/right.gif',
                                height: hands,
                              )),
                        ),
                      )
                    : Positioned(
                        right: 0,
                        child: FadeInRight(
                          child: Opacity(
                              opacity: 0.9,
                              child: Image.asset(
                                'assets/images/png/right.png',
                                height: hands,
                              )),
                        ),
                      ),
                groupCubit.crowdMix.clapsOn
                    ? Positioned(
                        left: 0,
                        child: FadeInLeft(
                          child: Opacity(
                              opacity: 0.9,
                              child: GifView.asset(
                                'assets/gif/left2.gif',
                                height: hands,
                              )),
                        ),
                      )
                    : Positioned(
                        left: 0,
                        child: FadeInLeft(
                          child: Opacity(
                              opacity: 0.9,
                              child: Image.asset(
                                'assets/images/png/left.png',
                                height: hands,
                              )),
                        ),
                      ),
                // خلوها over موال on the carpet under the seats, for the
                // poet whose turn it is.
                if (widget.isGroupPoet &&
                    widget.group.status == GroupStatus.started)
                  Positioned(
                    bottom: carpetTop + carpetH * 0.04,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // خلوها: stop the audience loop, or on the opening
                        // turn skip the موال and go straight to the verse.
                        // Its place stays, so موال never moves under a
                        // finger.
                        if (canRecord &&
                            (groupCubit.isAudioPlaying ||
                                groupCubit.isOpeningTurn))
                          SmallCircleButton(
                            title: "خلوها",
                            backgroundColor: const Color(0xff3D7A76),
                            onPressed: () => _handleKhaloohaPress(context),
                          )
                        else
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 0.5.h),
                            child: SizedBox.square(
                                dimension: SmallCircleButton.size),
                          ),
                        // A موال on my turn, once a turn. Pressed, it arms
                        // the mic (red "إلغاء" to take it back); the poet
                        // then holds the mic to sing it.
                        if (canRecord && !groupCubit.myMawalUsed)
                          ValueListenableBuilder<bool>(
                            valueListenable: groupCubit.mawalArmed,
                            builder: (context, armed, _) => SmallCircleButton(
                              title: armed ? "إلغاء" : "موال",
                              backgroundColor: armed
                                  ? const Color(0xffC62828)
                                  : const Color(0xff669694),
                              onPressed: () => _handleMawalPress(context),
                            ),
                          ),
                        // "اعادة" (re-record) removed: the WhatsApp-style
                        // recorder lets the poet preview and delete a clip
                        // before sending.
                      ],
                    ),
                  ),
                // The buzz and the tone when the turn becomes mine. No card:
                // the gold seat and the mic bar already say it, and the
                // stage keeps only the carpet, خلوها / موال and the crowd.
                if (widget.isGroupPoet)
                  Positioned(
                    top: 0,
                    child: YourTurnBanner(
                        crowdLooping: groupCubit.crowdMix.chanting,
                        showCard: false),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

