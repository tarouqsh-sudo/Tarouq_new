import 'package:animate_do/animate_do.dart' as animateDo;
import 'package:animated_reorderable_list/animated_reorderable_list.dart'
    as animatedList;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/local/group_avatar.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/group/local/duel_chip.dart';
import 'package:tarouq/app/features/group/utils/duel_status_change.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';

/// A narrow column above the mic button (beside the live comments): the
/// host's إيقاف / تخطّي, a short line on the duel's state, then "انضم
/// كشاعر" for someone who can still join. The seats sit on the carpet
/// (CarpetSeats). The hosts' poet tools are in the ⋯ menu; setting the
/// order (GroupCubit.poetReorderMode) turns the column into a list to drag.
class PoetsListSection extends StatefulWidget {
  final GroupModel group;

  /// "انضم الآن" / "تم إرسال طلبك", under the host's controls.
  final Widget? join;
  const PoetsListSection({super.key, required this.group, this.join});

  /// The column's width.
  static double get width => 19.w;

  /// The same for every duel now that the seats are on the carpet.
  static double widthFor(GroupModel group) => width;

  @override
  State<PoetsListSection> createState() => _PoetsListSectionState();
}

class _PoetsListSectionState extends State<PoetsListSection> {
  late final GroupCubit _cubit = context.read<GroupCubit>();
  List<GroupMember>? _poets;

  @override
  void initState() {
    super.initState();
    _poets = List<GroupMember>.from(widget.group.groupPoets ?? []);
    _cubit.poetReorderMode.addListener(_onReorderMode);
  }

  @override
  void didUpdateWidget(PoetsListSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newPoets = widget.group.groupPoets ?? [];
    bool poetsChanged = _poets == null || !listEquals(_poets, newPoets);

    // Not while a host drags them: their new order isn't saved yet.
    if (poetsChanged && !_cubit.poetReorderMode.value) {
      setState(() => _poets = List<GroupMember>.from(newPoets));
    }
  }

  @override
  void dispose() {
    _cubit.poetReorderMode.removeListener(_onReorderMode);
    super.dispose();
  }

  /// Entering or leaving the order mode: start from the saved order.
  void _onReorderMode() {
    if (!mounted) return;
    setState(
        () => _poets = List<GroupMember>.from(widget.group.groupPoets ?? []));
    if (_cubit.poetReorderMode.value) {
      AppSnackbars.showSnackBar(
          context, "انقر مطولاً على افاتار الشاعر لتغيير موقعه", primaryColor);
    }
  }

  void _saveReorderedPoets() {
    int groupType = widget.group.poetCount == 'two' ? 2 : 4;
    if (_poets != null && _poets!.isNotEmpty && _poets!.length == groupType) {
      // Store the reordered poets in the group cubit or local state
      _cubit.updateReorderedPoets(_poets!);

      AppSnackbars.showSnackBar(
          context, "تم حفظ ترتيب الشعراء بنجاح", primaryColor);
    } else {
      AppSnackbars.showSnackBar(
          context,
          "الرجاء الانتظار حتى يصبح عدد الشعراء مكافئ ل نوع المحاورة",
          Colors.red);
    }
    _cubit.poetReorderMode.value = false;
  }

  @override
  Widget build(BuildContext context) {
    final isCurrent = ModalRoute.of(context)!.isCurrent;

    return BlocListener<GroupCubit, GroupState>(
      listenWhen: (previous, current) =>
          previous.wasRemovedFromGroup != current.wasRemovedFromGroup &&
          isCurrent,
      listener: (context, state) {
        print("state.wasRemovedFromGroup:${state.wasRemovedFromGroup}");
        if (state.wasRemovedFromGroup) {
          AppDialogs.generalDialog(
            context,
            preventBackword: true,
            title: "تنبيه",
            contentText: "تمت إزالتك من المحاورة الرجاء المغادرة",
            firstButtonText: "حسناً",
            firstButtonFunc: () {
              context.goUntil(HomeWrapper.routeName);
            },
          );
        }
      },
      child: SizedBox(
        width: PoetsListSection.widthFor(widget.group),
        child: ValueListenableBuilder<bool>(
          valueListenable: _cubit.poetReorderMode,
          builder: (context, reordering, _) => AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.bottomCenter,
            child: reordering && _poets != null && _poets!.isNotEmpty
                ? _reorderColumn()
                : _seatColumn(),
          ),
        ),
      ),
    );
  }

  /// Where the duel is, in a word or two, above the seats (what the status
  /// bar under the banner used to say): live with its round, waiting for a
  /// poet or the start, paused, or over.
  Widget _stateCaption() {
    return BlocBuilder<GroupCubit, GroupState>(
      builder: (context, state) => ValueListenableBuilder<int>(
        valueListenable: _cubit.duelTick,
        builder: (context, _, __) {
          final group = state.group ?? widget.group;
          final round = _cubit.round;
          final (String text, Color color, bool live) = switch (group.status) {
            _ when group.isFinishedPool => (
                _cubit.leftPoetName == null
                    ? 'انتهت'
                    : 'انتهت · غادر ${_cubit.leftPoetName}',
                Colors.grey.shade700,
                false
              ),
            GroupStatus.started => (
                round == null ? 'مباشر' : 'الجولة $round',
                const Color(0xffD93A3A),
                true
              ),
            GroupStatus.stopped => ('متوقفة', const Color(0xff8A4B00), false),
            GroupStatus.finished => ('انتهت', Colors.grey.shade700, false),
            GroupStatus.not_started =>
              _cubit.connectedPoets < group.requiredPoets
                  ? ('بانتظار شاعر', const Color(0xff8A4B00), false)
                  : (
                      group.isPool ? 'تبدأ تلقائياً' : 'بانتظار البدء',
                      primaryColor,
                      false
                    ),
          };
          // Live: a red pill like the header's "مباشر", the round in
          // white; otherwise a white pill in the state's colour.
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: live ? color : Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(20),
              border: live ? null : Border.all(color: color.withOpacity(0.4)),
              boxShadow: [
                BoxShadow(
                    color: (live ? color : Colors.black)
                        .withOpacity(live ? 0.3 : 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (live)
                  const _LiveDot()
                else
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                        color: color.withOpacity(0.8), shape: BoxShape.circle),
                  ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 11.sp,
                          height: 1.15,
                          letterSpacing: 0,
                          fontWeight: FontWeight.w800,
                          color: live ? Colors.white : color)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// The host's hands on the live duel, over the seats: stop it, and skip
  /// the turn of the poet singing now. (Start and resume are the top
  /// bar's gold button.)
  Widget _hostControls() {
    return BlocBuilder<GroupCubit, GroupState>(
      builder: (context, state) {
        final group = state.group ?? widget.group;
        final live = _cubit.isHost &&
            group.status == GroupStatus.started &&
            !group.isFinishedPool;
        if (!live) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: 1.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HostControl(
                icon: Icons.pause_rounded,
                label: 'إيقاف',
                filled: false,
                onTap: () => changeDuelStatus(context, group),
              ),
              if (_cubit.canSkipTurn) ...[
                const SizedBox(width: 6),
                _HostControl(
                  icon: Icons.skip_next_rounded,
                  label: 'تخطّي',
                  filled: true,
                  onTap: () => confirmSkipTurn(context),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Where the duel is and the host's controls, then "انضم الآن". The
  /// seats themselves sit on the carpet (CarpetSeats).
  Widget _seatColumn() {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _hostControls(),
          _stateCaption(),
          if (widget.join != null) ...[
            SizedBox(height: 1.2.h),
            widget.join!,
          ],
        ],
      ),
    );
  }

  /// A host sets the order: the poets to drag, with save and cancel.
  Widget _reorderColumn() {
    return animateDo.FadeIn(
      duration: const Duration(milliseconds: 250),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 0.8.h, horizontal: 1.w),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildReorderableList(),
            SizedBox(height: 0.8.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: DuelChip(
                label: "حفظ",
                style: DuelChipStyle.filled,
                icon: Icons.check_rounded,
                onTap: _saveReorderedPoets,
              ),
            ),
            SizedBox(height: 0.6.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: DuelChip(
                label: "إلغاء",
                style: DuelChipStyle.light,
                icon: Icons.close_rounded,
                onTap: () => _cubit.poetReorderMode.value = false,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReorderableList() {
    return Container(
      // GroupAvatar (circle + a two-line name, ~56px) per poet.
      height: _poets!.length * 60.0,
      child: animatedList.AnimatedReorderableListView<GroupMember>(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        scrollDirection: Axis.vertical,
        items: _poets!,
        itemBuilder: (context, index) {
          final poet = _poets![index];
          return Container(
            key: ValueKey(poet.id),
            child: GroupAvatar(
                padding: const EdgeInsets.symmetric(vertical: 2),
                username: poet.userName ?? '',
                imageUrl: poet.userImage),
          );
        },
        onReorder: (int oldIndex, int newIndex) {
          setState(() {
            final item = _poets!.removeAt(oldIndex);
            _poets!.insert(newIndex, item);
          });
        },
        enterTransition: [animatedList.FadeIn(), animatedList.ScaleIn()],
        exitTransition: [animatedList.SlideInUp()],
        insertDuration: const Duration(milliseconds: 300),
        removeDuration: const Duration(milliseconds: 300),
        dragStartDelay: const Duration(milliseconds: 300),
        isSameItem: (a, b) => a.id == b.id,
      ),
    );
  }
}

/// A round host button over the seats, its word under it.
class _HostControl extends StatelessWidget {
  const _HostControl(
      {required this.icon,
      required this.label,
      required this.filled,
      required this.onTap});

  final IconData icon;
  final String label;

  /// The app's green with a white icon; else white with a green one.
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? primaryColor : Colors.white,
              border: Border.all(
                  color: filled ? Colors.white : primaryColor.withOpacity(0.5),
                  width: 1.4),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Icon(icon,
                size: 20, color: filled ? Colors.white : primaryColor),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(
                  fontSize: 10.5.sp,
                  height: 1.1,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                  shadows: [
                    Shadow(color: Colors.white.withOpacity(0.9), blurRadius: 4),
                  ])),
        ],
      ),
    );
  }
}

/// A white dot that breathes while the duel is live.
class _LiveDot extends StatefulWidget {
  const _LiveDot();

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.35, end: 1.0).animate(_pulse),
      child: Container(
        width: 7,
        height: 7,
        decoration:
            const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      ),
    );
  }
}
