import 'dart:async';
import 'dart:developer';

import 'package:animate_do/animate_do.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:tarouq/core/utils/sheet_util.dart';
import 'package:tarouq/app/features/group/bottom_sheets/invite_bottom_sheet.dart';
import 'package:tarouq/app/features/group/bottom_sheets/join_requests_bottom_sheet.dart';
import 'package:tarouq/app/features/group/models/join_request.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/app/features/group/bottom_sheets/blocked_users_sheet.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/group/local/duel_chip.dart';
import 'package:tarouq/app/features/group/utils/duel_status_change.dart';
import 'package:tarouq/app/features/group/utils/stage_insets.dart';
import 'package:tarouq/app/features/themes/view/theme_detail_screen.dart';
import 'package:tarouq/app/global/widgets/live_group_badge.dart';
import 'package:tarouq/app/features/group/utils/group_exit_utils.dart';
import 'package:tarouq/app/features/group/widgets/audio_control_dialog.dart';
import 'package:tarouq/app/features/group/widgets/crowd_mute_button.dart';
import 'package:tarouq/app/features/group/widgets/duel_connection_banner.dart';
import 'package:tarouq/app/features/group/widgets/duel_intro_overlay.dart';
import 'package:tarouq/app/features/group/widgets/gift_banner.dart';
import 'package:tarouq/app/features/group/widgets/kept_seat_note.dart';
import 'package:tarouq/app/features/group/widgets/voice_player.dart';
import 'package:tarouq/app/features/home/view/drawer.dart';
import 'package:tarouq/app/features/group/local/voice_recorder.dart';
import 'package:tarouq/app/features/group/sections/comments_section.dart';
import 'package:tarouq/app/features/group/sections/group_header_section.dart';
import 'package:tarouq/app/features/group/sections/group_primary_section.dart';
import 'package:tarouq/app/features/group/sections/poets_list_section.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/socket_connection_widget.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/navigation/route_observer.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/app/features/group/local/duel_join_chip.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';

import 'create_group_screen.dart';

import 'package:tarouq/app/features/group/widgets/flash_messages.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';

class GroupScreen extends StatefulWidget {
  static const String routeName = '/GroupScreen';
  final int groupId;
  const GroupScreen({super.key, required this.groupId});

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late GroupCubit groupCubit;
  Future<bool> _onWillPop() async {
    final group = context.read<GroupCubit>().state.group;
    if (group == null ||
        (!group.isJoined && !group.isGroupPoet && !group.isManager)) {
      // context.pop();

      return true;
    }
    if (group.isCreator) {
      // A performing owner in a running duel is asked first; on yes the
      // dialog leaves the channel and closes the screen itself.
      if (GroupExitUtils.leavingStopsDuel(group)) {
        await GroupExitUtils.showExitConfirmationDialog(context, group);
        return false;
      }
      context.read<GroupCubit>().leaveGroupChannel();
      return true;
    }
    // final result = await AppDialogs.generalDialog(
    //   context,
    //   title: "تنبيه",
    //   contentText: "هل تريد الخروج من المحاورة؟",
    //   firstButtonText: "نعم",
    //   secondButtonText: "لا",
    //   firstButtonFunc: () {
    //     context.read<GroupCubit>().leaveGroup(group.id);
    //   },
    //   secondButtonFunc: () {
    //     context.read<GroupCubit>().leaveGroupChannel();
    //     context.pop();
    //     context.pop();
    //   },
    // );
    await GroupExitUtils.showExitConfirmationDialog(context, group);
    return false;
  }

  @override
  void initState() {
    groupCubit = context.read<GroupCubit>();
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    context.read<GroupCubit>().fetchGroupDetail(widget.groupId);
    AppRouteObserver.isOnGroupScreen = true; // Set flag when screen initializes
    _noticeSubscription = groupCubit.noticeStream.listen((notice) {
      if (mounted) AppSnackbars.showSnackBar(context, notice, primaryColor);
    });
    _keepAwake(groupCubit.state);
    _awakeSubscription = groupCubit.stream.listen(_keepAwake);
    groupCubit.duelTick.addListener(_onDuelTick);
  }

  /// A duel event changes the status in place (no new state to listen
  /// to), and duelTick ticks before the event is applied: look right after.
  void _onDuelTick() => scheduleMicrotask(() {
        if (mounted) _keepAwake(groupCubit.state);
      });

  StreamSubscription<String>? _noticeSubscription;
  StreamSubscription<GroupState>? _awakeSubscription;

  /// Whether the screen is being kept on (null: not set yet).
  bool? _awake;

  /// While the duel runs the screen stays on, so a listener's phone
  /// doesn't lock mid-verse. Paused, finished or not started yet: it may
  /// sleep again as usual.
  void _keepAwake(GroupState state) {
    final awake = state.group?.id == widget.groupId &&
        state.group?.status == GroupStatus.started;
    if (awake == _awake) return;
    _awake = awake;
    WakelockPlus.toggle(enable: awake);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        groupCubit.onAppPaused();
        break;
      case AppLifecycleState.resumed:
        groupCubit.onAppResumed();
        // Set it again: a video played on top of the duel turns it off
        // when it ends.
        _awake = null;
        _keepAwake(groupCubit.state);
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    _noticeSubscription?.cancel();
    _awakeSubscription?.cancel();
    groupCubit.duelTick.removeListener(_onDuelTick);
    if (_awake ?? false) WakelockPlus.disable();
    WidgetsBinding.instance.removeObserver(this);
    groupCubit.socketRepo.dispose();
    groupCubit.audioRecorder.dispose();
    AppRouteObserver.isOnGroupScreen = false; // Clear flag when screen disposes

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // print(groupCubit.socketRepo.isConnected);
    final isCurrent = ModalRoute.of(context)!.isCurrent;

    return Stack(
      children: [
        BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            return BlocListener<GroupCubit, GroupState>(
              listenWhen: (previous, current) =>
                  previous.leaveGroupStatus != current.leaveGroupStatus,
              listener: (context, state) {
                state.leaveGroupStatus == Status.loading
                    ? Loader.show()
                    : Loader.dismiss();
                if (state.leaveGroupStatus == Status.failed) {
                  AppDialogs.failedDialog(context, networkError: state.e);
                }
                if (state.leaveGroupStatus == Status.loaded) {
                  AppSnackbars.showSnackBar(
                      context, "تم الخروج من المحاورة بنجاح", primaryColor);
                  context
                      .read<GroupListCubit>()
                      .updateGroupJoinStatus(state.leavingGroupId!, false);
                  context
                      .read<GroupCubit>()
                      .leaveGroupChannel(groupLeave: true);

                  // Navigate to the destination screen if provided
                  if (state.destinationScreen != null) {
                    context.go(state.destinationScreen!,
                        arguments: state.destinationArguments,
                        replacement: true);
                  } else {
                    // context.pop();
                    context.pop();
                  }
                }
              },
              child: BlocListener<GroupCubit, GroupState>(
                listenWhen: (previous, current) =>
                    previous.groupDeleteStatus != current.groupDeleteStatus ||
                    (!previous.blockedFromGroup && current.blockedFromGroup),
                listener: (context, state) {
                  // 41a: a host blocked us. Leave the duel, and stop showing
                  // it in our lists (Laravel hides it from now on).
                  if (state.blockedFromGroup) {
                    context
                        .read<GroupListCubit>()
                        .removeGroup(state.group?.id ?? widget.groupId);
                    AppDialogs.generalDialog(
                      context,
                      title: "تنبيه",
                      contentText: "تم حظرك من هذه المحاورة",
                      firstButtonText: "حسناً",
                      preventBackword: true,
                      firstButtonFunc: () =>
                          context.goUntil(HomeWrapper.routeName),
                    );
                    return;
                  }
                  // Handle group deletion
                  if (state.groupDeleteStatus == Status.loaded) {
                    AppDialogs.generalDialog(
                      context,
                      title: "تنبيه",
                      contentText: "تم حذف المحاورة من قبل المدير",
                      firstButtonText: "خروج",
                      preventBackword: true,
                      firstButtonFunc: () {
                        context.pop();
                        context.goUntil(HomeWrapper.routeName);
                      },
                    );
                  }
                },
                child: BlocConsumer<GroupCubit, GroupState>(
                    listenWhen: (previous, current) =>
                        previous.joinGroupStatus != current.joinGroupStatus,
                    listener: (context, state) {
                      state.joinGroupStatus == Status.loading
                          ? Loader.show()
                          : Loader.dismiss();
                      if (state.joinGroupStatus == Status.loaded &&
                          !state.group!.isRequested) {
                        AppSnackbars.showSnackBar(
                            context, "تم الانضمام بنجاح", primaryColor);
                        context
                            .read<GroupListCubit>()
                            .updateGroupJoinStatus(state.joiningGroupId!, true);
                      }
                      if (state.joinGroupStatus == Status.failed) {
                        AppDialogs.failedDialog(context, networkError: state.e);
                      }
                    },
                    builder: (context, state) {
                      if (state.groupDetailStatus == Status.loading) {
                        return Container(
                          color: Colors.white,
                          child: Stack(
                            children: [
                              PositionedDirectional(
                                start: -58.w,
                                end: 4.w,
                                child: Image.asset(
                                    AppAssets.arabicDecorationUpImage,
                                    height: 50.3.h),
                              ),
                              PositionedDirectional(
                                bottom: 0,
                                start: -58.w,
                                end: 4.w,
                                child: Image.asset(
                                    AppAssets.arabicDecorationDownImage,
                                    height: 50.3.h),
                              ),
                              CustomScaffold(
                                resizeToAvoidBottomInset: false,
                                toolbarHeight: 40,
                                withBackground: false,
                                backgroundColor: Colors.white.withOpacity(0.8),
                                withAppbar: true,
                                titleAppbar: '',
                                titleAppbarTextStyle: Ts.bodyMedium,
                                withNavBar: false,
                                body: ShimmerWidget(type: ShimmerType.group),
                              ),
                            ],
                          ),
                        );
                      }

                      // The server refused our subscribe (34a): the same
                      // screen as a 404 from the details call.
                      if (state.duelUnavailable) {
                        return const CustomScaffold(
                          withAppbar: true,
                          withNavBar: false,
                          body: _DuelNotAvailable(),
                        );
                      }

                      if (state.groupDetailStatus == Status.failed) {
                        // A 404 is a duel that's gone (pool duels are
                        // deleted 24 h after they end) or one this user
                        // can't open (a private duel), so don't say it ended.
                        if (state.e?.errorType == ErrorType.notFound) {
                          return const CustomScaffold(
                            withAppbar: true,
                            withNavBar: false,
                            body: _DuelNotAvailable(),
                          );
                        }
                        return Center(
                          child: TryAgain(
                              error: state.e,
                              onPressed: () => context
                                  .read<GroupCubit>()
                                  .fetchGroupDetail(widget.groupId)),
                        );
                      }
                      final group = state.group!;
                      return WillPopScope(
                          onWillPop: _onWillPop,
                          child: Stack(
                            children: [
                              PositionedDirectional(
                                start: -58.w,
                                end: 4.w,
                                child: Image.asset(
                                    AppAssets.arabicDecorationUpImage,
                                    height: 50.3.h),
                              ),
                              PositionedDirectional(
                                bottom: 0,
                                start: -58.w,
                                end: 4.w,
                                child: Image.asset(
                                    AppAssets.arabicDecorationDownImage,
                                    height: 50.3.h),
                              ),
                              // The theme's picture fills the whole
                              // screen, down past the mic bar to the edge.
                              Positioned.fill(
                                child: Opacity(
                                  opacity: .8,
                                  child: state.group!.theme!.activeBackground !=
                                          null
                                      ? AppCachedImage(
                                          width: double.infinity,
                                          height: double.infinity,
                                          fit: BoxFit.cover,
                                          url: state.group!.theme!
                                              .activeBackground!.background)
                                      : null
                                  // Image.asset(
                                  //     AppAssets.onBoardingBackgroundImage3,
                                  //     width: 100.w,
                                  //     height: 100.h,
                                  //     fit: BoxFit.cover),
                                  ),
                              ),
                              CustomScaffold(
                                resizeToAvoidBottomInset: false,
                                // The comments and the mic bar sit a little
                                // into the bottom inset (StageBottomGap).
                                extendBodyIntoBottomInset: true,
                                toolbarHeight: 62,
                                withBackground: false,
                                backgroundColor: Colors.white.withOpacity(0.4),
                                withAppbar: true,
                                // The duel's name leads the bar, bold, with
                                // who's watching under it, as on a live
                                // stream; the bar keeps only the crowd's
                                // sound, the host's start and ⋯.
                                titleAppbar: group.name,
                                titleAppbarTextStyle: Ts.bodyLarge.copyWith(
                                  fontSize: 19.sp,
                                  height: 1.2,
                                  letterSpacing: 0,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xff123F3B),
                                  // Clear over the calligraphy behind it.
                                  shadows: [
                                    Shadow(
                                        color: Colors.white.withOpacity(0.95),
                                        blurRadius: 6),
                                  ],
                                ),
                                centerTitleAppBar: false,
                                subtitleAppbar: _TitleLine(group: group),
                                drawer: const CustomDrawer(),
                                withNavBar: false,
                                leadingOnPressed: () async {
                                  if (!group.isJoined &&
                                      !group.isGroupPoet &&
                                      !group.isManager &&
                                      !group.isCreator) {
                                    context.pop();
                                    return;
                                  }
                                  final result = await _onWillPop();
                                  if (result && mounted) {
                                    context.pop();
                                  }
                                },
                                actionsAppBar: [
                                  // The crowd's sound on this phone, for
                                  // anyone in the room.
                                  const CrowdMuteButton(),
                                  SizedBox(width: 2.w),
                                  // The host's start / resume: gold, by
                                  // the menu.
                                  if (_canStart(context, group)) ...[
                                    _StartButton(group: group),
                                    SizedBox(width: 2.w),
                                  ],
                                  // ⋯ for everyone: the notifications, and
                                  // the hosts' tools (the poets, join
                                  // requests, managers, followers, the
                                  // order, speeds, the blocked list,
                                  // editing the duel) for those who have
                                  // them.
                                  _HostToolsButton(
                                    group: group,
                                    canBlock:
                                        context.read<GroupCubit>().canBlock,
                                  ),
                                  SizedBox(width: 2.w),
                                ],
                                body: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    FadeInUp(
                                      child: StageBottomGap(
                                        child: Column(
                                        children: [
                                          DuelConnectionBanner(
                                              isPoet: group.isGroupPoet),
                                          const GroupHeaderSection(),
                                          if (group.hasKeptPoetSeat)
                                            const KeptSeatNote(),
                                          // The carpet, the crowd and
                                          // خلوها / موال, right under the
                                          // banner (no status bar: the
                                          // seats' column says where the
                                          // duel is).
                                          Expanded(
                                            flex: 4,
                                            child: GroupPrimarySection(
                                                group: group,
                                                isGroupPoet:
                                                    group.isGroupPoet),
                                          ),
                                          // The comments, with the poets'
                                          // seats on the left above the mic
                                          // button.
                                          CommentsSection(
                                            group: group,
                                            side: PoetsListSection(
                                              group: group,
                                              // Not a member yet: join as
                                              // a viewer. Poets only get a
                                              // seat by invitation; a seat
                                              // asked for earlier still
                                              // shows as waiting.
                                              join: group.isRequested ||
                                                      !group.isGroupPoet &&
                                                      !group.isManager &&
                                                      !group.isCreator &&
                                                      !group.isJoined &&
                                                      !group.isFinishedPool &&
                                                      !group.hasKeptPoetSeat
                                                  ? DuelJoinChip(group: group)
                                                  : null,
                                            ),
                                          ),
                                        ],
                                      ),
                                      ),
                                    ),
                                    if (group.isGroupPoet)
                                      const VoiceRecorder(),
                                  ],
                                ),
                              ),
                            ],
                          ));
                    }),
              ),
            );
          },
        ),
        Positioned(left: 0, bottom: 10.h, child: const FlashMessagesWidget()),
        // Gifts sent in this room (46a), at the top, right under the status
        // bar. It never takes a tap, so the top bar's buttons still work.
        Positioned(
            top: MediaQuery.of(context).padding.top + 4,
            left: 12,
            right: 12,
            child: const GiftBannerWidget()),
        VoicePlayer(),
        const DuelIntroOverlay(),
      ],
    );
  }
}

/// A duel the server answers 404 for: it may be gone (pool duels are deleted
/// 24 h after they end) or not open to this user (a private duel).
class _DuelNotAvailable extends StatelessWidget {
  const _DuelNotAvailable();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy_rounded,
                size: 54, color: primaryColor.withOpacity(0.75)),
            SizedBox(height: 2.h),
            Texts.medium('هذه المحاورة غير متاحة',
                color: primaryColor, textAlign: TextAlign.center),
            SizedBox(height: 1.h),
            Texts.small('قد تكون انتهت، أو لا يمكنك الوصول إليها.',
                color: secondaryGrayColor, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// The hosts' tools behind one button in the duel's top bar: inviting
/// poets and managers, answering join requests (30a; their count shows on
/// the button), the poets' order (before the start), the crowd's speeds,
/// who was blocked (41a) and editing the duel (its creator, only while it
/// isn't running).
/// A host can start the duel, or resume it after a stop.
bool _canStart(BuildContext context, GroupModel group) =>
    context.read<GroupCubit>().isHost &&
    !group.isFinishedPool &&
    (group.status == GroupStatus.not_started ||
        group.status == GroupStatus.stopped);

/// "بدء" / "استئناف" in the top bar, gold: the host's main action. It says
/// what the start still waits for when it can't start yet.
class _StartButton extends StatelessWidget {
  const _StartButton({required this.group});

  final GroupModel group;

  @override
  Widget build(BuildContext context) {
    return DuelChip(
      label: group.status == GroupStatus.stopped ? 'استئناف' : 'بدء',
      style: DuelChipStyle.gold,
      icon: Icons.play_arrow_rounded,
      pulse: true,
      onTap: () => changeDuelStatus(context, group),
    );
  }
}

/// Under the duel's name: a pool duel's tag, how many are watching (a red
/// dot while it's live) and the connection's state.
class _TitleLine extends StatelessWidget {
  const _TitleLine({required this.group});

  final GroupModel group;

  @override
  Widget build(BuildContext context) {
    final live = group.status == GroupStatus.started;
    const ink = Color(0xff123F3B);
    final style = Ts.bodySmall.copyWith(
        fontSize: 12.5.sp,
        height: 1.1,
        letterSpacing: 0,
        fontWeight: FontWeight.w700,
        color: ink);
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (group.isPool) ...[
            const GroupTag.pool(),
            const SizedBox(width: 6),
          ],
          // A white pill, clear over the calligraphy: "مباشر" in red while
          // it's live, then how many are watching.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.92),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ink.withOpacity(0.12)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 1)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (live) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xffE53935),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('مباشر',
                        style: style.copyWith(
                            fontSize: 11.sp, color: Colors.white)),
                  ),
                  const SizedBox(width: 6),
                ],
                const Icon(Icons.visibility_rounded, size: 16, color: ink),
                const SizedBox(width: 4),
                Text('${group.membersCount}', style: style),
                const SizedBox(width: 3),
                Text('يشاهدون',
                    style: style.copyWith(
                        fontWeight: FontWeight.w600,
                        color: ink.withOpacity(0.8))),
              ],
            ),
          ),
          const GroupSocketStatus(),
        ],
      ),
    );
  }
}

class _HostToolsButton extends StatelessWidget {
  const _HostToolsButton({required this.group, required this.canBlock});

  final GroupModel group;
  final bool canBlock;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GroupCubit>();
    // A plain IconButton like its neighbours in the bar (a PopupMenuButton
    // squeezed into the 30px circle missed taps), opening the menu itself.
    return ValueListenableBuilder<List<JoinRequest>>(
      valueListenable: cubit.joinRequests,
      builder: (context, requests, _) {
        final waiting = cubit.canAnswerJoinRequests ? requests.length : 0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: 15,
              child: IconButton(
                padding: EdgeInsets.zero,
                tooltip: 'المزيد',
                onPressed: () => _open(context),
                icon: const Icon(Icons.more_horiz_rounded, size: 20),
              ),
            ),
            // Poets asking for a seat: answered from the menu.
            if (waiting > 0)
              PositionedDirectional(
                top: -4,
                end: -4,
                child: IgnorePointer(
                  child: ZoomIn(
                    child: Container(
                      constraints:
                          const BoxConstraints(minWidth: 16, minHeight: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xffF4B740),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Text('$waiting',
                          style: const TextStyle(
                              fontSize: 9.5,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              color: Color(0xff3A2A06))),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _open(BuildContext context) async {
    final cubit = context.read<GroupCubit>();
    final requests =
        cubit.canAnswerJoinRequests ? cubit.joinRequests.value.length : 0;
    // The owner and managers; in a pool duel (nobody owns it), its host
    // for what the server lets them do there: viewers, speeds, the theme.
    final host = group.hasPrivileges || cubit.isPoolHost;
    // The order is set before the duel starts.
    final canReorder =
        group.hasPrivileges && group.status != GroupStatus.started;
    final box = context.findRenderObject() as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
    final below =
        box.localToGlobal(Offset(0, box.size.height + 8), ancestor: overlay);
    final value = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
          below & box.size, Offset.zero & overlay.size),
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      items: [
        // 40a: close or reopen the comments for everyone.
        if (cubit.isHost)
          cubit.commentsEnabled.value
              ? _item('comments', Icons.comments_disabled_outlined,
                  'إيقاف التعليقات')
              : _item('comments', Icons.add_comment_outlined,
                  'تفعيل التعليقات',
                  highlight: true),
        // A pool duel takes no new poets or managers (403).
        if (group.hasPrivileges && !group.isPool)
          _item('poets', Icons.person_add_alt_1_rounded, 'تحديث الشعراء'),
        if (requests > 0)
          _item('requests', Icons.how_to_reg_rounded, 'قبول طلبات ($requests)',
              highlight: true),
        if (group.hasPrivileges && !group.isPool)
          _item('managers', Icons.admin_panel_settings_outlined,
              'دعوة المشرفين'),
        if (host)
          _item('followers', Icons.group_add_outlined, 'دعوة المتابعين'),
        if (canReorder)
          _item('order', Icons.swap_horiz_rounded, 'ترتيب الشعراء'),
        if (host) _item('speeds', Icons.tune_rounded, 'ضبط مستوى الصوت'),
        if (canBlock) _item('blocked', Icons.block_rounded, 'المحظورون'),
        if (group.isCreator)
          _item('edit', Icons.mode_edit_outlined, 'تعديل المحاورة'),
        if ((group.isCreator || cubit.isPoolHost) && group.theme != null)
          _item(
              'theme',
              Icons.workspace_premium_outlined,
              group.theme!.isPaid
                  ? 'الثيم: ${group.theme!.name}'
                  : 'ترقية الثيم'),
        _item('notifications', Icons.notifications_none_outlined,
            'الإشعارات'),
      ],
    );
    if (value == null || !context.mounted) return;
    switch (value) {
      case 'notifications':
        _openNotifications(context);
      case 'comments':
        cubit.setCommentsEnabled(!cubit.commentsEnabled.value);
      case 'theme':
        context.go(ThemeDetailScreen.routeName);
      case 'poets':
        showSheet(
          isScrollControlled: true,
          context,
          InviteBottomSheet(
              title: 'الشعراء',
              group: group,
              inviteUserRole: InvitedUserRole.poet),
        );
      case 'requests':
        showSheet(context, const JoinRequestsBottomSheet(),
            isScrollControlled: true);
      case 'managers':
        showSheet(
          isScrollControlled: true,
          context,
          InviteBottomSheet(
              title: 'المشرفين',
              group: group,
              inviteUserRole: InvitedUserRole.manager),
        );
      case 'followers':
        showSheet(
          isScrollControlled: true,
          context,
          InviteBottomSheet(
              title: 'المتابعين',
              group: group,
              inviteUserRole: InvitedUserRole.user),
        );
      case 'order':
        cubit.poetReorderMode.value = true;
      case 'speeds':
        showDialog(
          context: context,
          builder: (_) => AudioControlDialog(
            initialAudienceSpeed: group.audienceSpeed ?? 1.0,
            initialClappingSpeed: group.applauseSpeed ?? 1.0,
          ),
        );
      case 'blocked':
        showSheet(context, const BlockedUsersSheet(), isScrollControlled: true);
      case 'edit':
        if (group.status == GroupStatus.started) {
          AppSnackbars.showSnackBar(
              context, 'الرجاء إيقاف المحاورة قبل تعديل المجموعة', Colors.red);
        } else {
          context.go(CreateGroupScreen.routeName, arguments: true);
        }
    }
  }

  /// The notifications page: a member leaving the duel confirms first.
  Future<void> _openNotifications(BuildContext context) async {
    if (await context.isGuestUser() != null) return;
    if (!context.mounted) return;
    if (group.isJoined || group.isGroupPoet) {
      GroupExitUtils.showExitConfirmationDialog(context, group,
          destinationScreen: NotificationScreen.routeName);
    } else {
      context.go(NotificationScreen.routeName);
    }
  }

  PopupMenuItem<String> _item(String value, IconData icon, String label,
      {bool highlight = false}) {
    const gold = Color(0xffB8862B);
    final color = highlight ? gold : primaryColor;
    return PopupMenuItem<String>(
      value: value,
      height: 44,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Text(label,
              style: Ts.bodyMedium.copyWith(
                  fontSize: 15,
                  letterSpacing: 0,
                  color: color,
                  fontWeight: highlight ? FontWeight.w700 : null)),
        ],
      ),
    );
  }
}
