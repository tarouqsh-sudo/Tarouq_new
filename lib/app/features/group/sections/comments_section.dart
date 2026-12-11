import 'dart:async';
import 'dart:math' as math;

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:tarouq/app/features/group/utils/block_utils.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/utils/stage_insets.dart';
import 'package:tarouq/app/features/group/bottom_sheets/comment_bottom_sheet.dart';
import 'package:tarouq/app/features/group/local/stage_actions.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/comment_model.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/styles/style.dart';

class CommentsSection extends StatefulWidget {
  final GroupModel group;

  /// The poets' seats (PoetsListSection), on the left above the mic button.
  final Widget? side;
  const CommentsSection({super.key, required this.group, this.side});

  @override
  State<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends State<CommentsSection> {
  /// Oldest first; the newest is at the bottom of the stage.
  final List<Comment> comments = [];
  late StreamSubscription<Comment> _commentSubscription;
  final ScrollController _scrollController = ScrollController();

  /// How many of the latest comments the stage shows, and keeps.
  static const _shown = 20;
  static const _kept = 50;

  /// The comment that just arrived, which slides in.
  String? _freshKey;

  late final GroupCubit _cubit;
  late final StreamSubscription<Map<String, dynamic>> _profileUpdates;

  /// The field on the stage (viewers and hosts, not poets: they have the
  /// mic bar). While it's being typed in, the stage rises above the
  /// keyboard, so the latest comments stay in view.
  final TextEditingController _commentCtrl = TextEditingController();
  final FocusNode _commentFocus = FocusNode();
  final GlobalKey _stageKey = GlobalKey();

  /// Between the stage's bottom and the screen's, measured as typing
  /// starts: the keyboard covers that much before it reaches the stage.
  double _belowStage = 0;

  /// The section's drop towards the bottom edge, as last built.
  double _drop = 0;

  /// Typing a comment: in this field, or in a poet's mic bar.
  bool get _typing => _commentFocus.hasFocus || _cubit.poetTyping.value;

  bool get _canType =>
      (widget.group.isJoined || widget.group.hasPrivileges) &&
      !widget.group.isGroupPoet;

  /// The list shows its newest comment. Scrolled up to read older ones,
  /// new comments don't pull it down: a pill counts them instead.
  bool _atBottom = true;
  int _unseen = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _cubit = context.read<GroupCubit>();
    _cubit.micBarSpace.addListener(_onMicBarChanged);
    _profileUpdates = _cubit.profileUpdates.listen(_onProfileUpdated);
    _commentFocus.addListener(_onTypingChanged);
    _cubit.poetTyping.addListener(_onTypingChanged);
    _listenToNewComments();
  }

  void _onTypingChanged() {
    if (!mounted) return;
    if (_typing) {
      // Not lifted yet, so this is where the stage really sits.
      final box = _stageKey.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        // Without the drop: it goes away while typing.
        final bottom = box.localToGlobal(Offset(0, box.size.height)).dy - _drop;
        _belowStage =
            (MediaQuery.sizeOf(context).height - bottom).clamp(0.0, 400.0);
      }
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  /// Where the stage would sit unlifted ([lift] is applied now), as a gap
  /// above the screen's bottom.
  void _remeasure(double lift) {
    if (!mounted || !_typing) return;
    final box = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy + lift;
    final below =
        (MediaQuery.sizeOf(context).height - bottom).clamp(0.0, 400.0);
    if ((below - _belowStage).abs() > 0.5) setState(() => _belowStage = below);
  }

  void _sendComment() {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    _cubit.sendComment(text);
    _commentCtrl.clear();
    _commentFocus.unfocus();
  }

  /// 39a: a commenter changed name or picture: their comments show it.
  void _onProfileUpdated(Map<String, dynamic> update) {
    final id = int.tryParse(update['id']?.toString() ?? '');
    final name = update['name']?.toString();
    if (!mounted || id == null || name == null) return;
    if (!comments.any((c) => c.userId == id)) return;
    setState(() {
      for (var i = 0; i < comments.length; i++) {
        if (comments[i].userId == id) {
          comments[i] = comments[i]
              .withAuthor(name: name, image: update['image']?.toString());
        }
      }
    });
  }

  /// The list's bottom moved (a poet's mic bar appeared, changed or went):
  /// keep the newest comment in view.
  void _onMicBarChanged() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

  static String _keyOf(Comment c) => c.id.isNotEmpty
      ? c.id
      : '${c.userId}|${c.createdAt?.millisecondsSinceEpoch}|${c.comment}';

  void _listenToNewComments() {
    _commentSubscription =
        context.read<GroupCubit>().commentStream.listen((comment) {
      if (!mounted) return;
      final key = _keyOf(comment);
      if (comments.any((c) => _keyOf(c) == key)) return;
      setState(() {
        comments.add(comment);
        if (comments.length > _kept) {
          comments.removeRange(0, comments.length - _kept);
        }
        _freshKey = key;
        // Mine always shows; others wait while older ones are being read.
        if (!_atBottom && comment.userId != _cubit.currentUserId) _unseen++;
      });
      if (_atBottom || comment.userId == _cubit.currentUserId) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    });
  }

  void _onScroll() {
    final position = _scrollController.position;
    final atBottom = position.pixels >= position.maxScrollExtent - 24;
    if (atBottom == _atBottom) return;
    setState(() {
      _atBottom = atBottom;
      if (atBottom) _unseen = 0;
    });
  }

  /// The first page from the server (newest first), added before anything
  /// that arrived live meanwhile.
  void _addLoaded(List<Comment> newestFirst) {
    final known = comments.map(_keyOf).toSet();
    final older =
        newestFirst.reversed.where((c) => !known.contains(_keyOf(c))).toList();
    if (older.isEmpty) return;
    setState(() => comments.insertAll(0, older));
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (!mounted) return;
    if (_scrollController.hasClients) {
      _scrollController
          .animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      )
          .then((_) {
        // The list may have grown meanwhile (the keyboard closing as the
        // comment arrives): finish on the newest one, never half of it.
        if (!mounted || !_scrollController.hasClients) return;
        final position = _scrollController.position;
        if (position.pixels < position.maxScrollExtent) {
          _scrollController.animateTo(position.maxScrollExtent,
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut);
        }
      });
    }
  }

  @override
  void dispose() {
    _cubit.micBarSpace.removeListener(_onMicBarChanged);
    _commentFocus.removeListener(_onTypingChanged);
    _cubit.poetTyping.removeListener(_onTypingChanged);
    _commentFocus.dispose();
    _commentCtrl.dispose();
    _profileUpdates.cancel();
    _commentSubscription
        .cancel(); // Cancel the subscription when widget is disposed
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose(); // Dispose the scroll controller
    super.dispose();
  }

  /// While typing, how many one-line comments show above the field: the
  /// latest few, so the stage and the seats stay in view over them.
  static const _typingRows = 4;

  /// One comment's row: a bubble with the name over a line of text (the
  /// tallest of it and the picture) and the gap under it.
  double get _rowHeight =>
      math.max(10.5.sp * 1.3 + 13.5.sp * 1.3 + 9, 32.0) + 0.7.h;

  /// The latest comments on the right, the newest at the bottom, in a box
  /// as tall as the space under the stage (as many as fit show at once);
  /// older ones scroll inside it and melt away at its top. While typing
  /// the box rises with the field and keeps to the latest few.
  Widget _buildList() {
    final visible = comments.length > _shown
        ? comments.sublist(comments.length - _shown)
        : comments;
    final typing = _typing;
    return LayoutBuilder(
      builder: (context, box) => Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: typing
                  ? math.min(box.maxHeight, _typingRows * _rowHeight + 12)
                  : box.maxHeight),
          child: Stack(
            children: [
              ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: const [Colors.transparent, Colors.black],
                  stops: [0, (12 / rect.height).clamp(0.0, 0.2)],
                ).createShader(rect),
                // Only as tall as its comments: a few sit at the bottom.
                child: ListView.builder(
                  controller: _scrollController,
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(top: 4),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final comment = visible[index];
                    final item = _LiveComment(comment: comment);
                    final key = _keyOf(comment);
                    return key == _freshKey
                        ? _CommentEntrance(key: ValueKey(key), child: item)
                        : item;
                  },
                ),
              ),
              if (_unseen > 0)
                PositionedDirectional(
                  bottom: 0.6.h,
                  start: 0,
                  child: _NewCommentsPill(
                    count: _unseen,
                    onTap: () {
                      setState(() => _unseen = 0);
                      _scrollToBottom();
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupCubit = context.read<GroupCubit>();
    final typing = _typing;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // Up with the keyboard, over the stage above, while typing.
    final lift = typing ? math.max(0.0, keyboard - _belowStage) : 0.0;
    // The keyboard also takes the bottom safe area away, so the stage
    // settles lower than where it was measured: measure again, once the
    // frame is laid out, until it holds still.
    if (typing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _remeasure(lift));
    }
    // How much lower than while typing the stage sits now: the screen's
    // StageBottomGap drops it towards the bottom edge, except with the
    // keyboard up (the mic bar drops alike).
    _drop = typing ? 0.0 : stageBottomDrop(context);
    return BlocListener<GroupCubit, GroupState>(
      listenWhen: (previous, current) =>
          previous.countedCommentsStatus != current.countedCommentsStatus,
      listener: (context, state) {
        if (state.countedCommentsStatus == Status.loaded) {
          _addLoaded(groupCubit.state.countedComments ?? const []);
        }
      },
      // Most of the screen: the stage above keeps the carpet and the crowd.
      child: Expanded(
        flex: 6,
        child: Transform.translate(
          offset: Offset(0, typing ? -lift : 0.0),
          child: Stack(
            children: [
              // While typing, a soft dark fade from the bottom (as on
              // TikTok): the comments read over the carpet and the seats.
              // Edge to edge, behind the comments and the field.
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: typing ? 1 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0),
                            Colors.black.withOpacity(0.35),
                            Colors.black.withOpacity(0.7),
                          ],
                          stops: const [0, 0.4, 1],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                key: _stageKey,
                padding: EdgeInsets.symmetric(horizontal: 3.w),
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          // The comments on the right, as on a live stream.
                          Expanded(
                            // Never under a poet's mic bar ("الشاعر" and its
                            // field): the list ends above it.
                            child: ValueListenableBuilder<double>(
                              valueListenable: _cubit.micBarSpace,
                              builder: (context, micBar, list) => Padding(
                                padding: EdgeInsets.only(
                                    bottom: micBar > 0 ? micBar + 0.5.h : 0),
                                child: list,
                              ),
                              child: _buildList(),
                            ),
                          ),
                          // The poets' seats on the left, above the mic
                          // button; aside while typing, so the comments
                          // get the room.
                          if (widget.side != null) ...[
                            SizedBox(width: 2.w),
                            _HiddenWhileTyping(
                              typing: typing,
                              child: ValueListenableBuilder<double>(
                                valueListenable: _cubit.micBarSpace,
                                builder: (context, micBar, side) => Padding(
                                  // Without a comment field under it (not
                                  // a member yet), its join button lines
                                  // up with the bottom row (the field's
                                  // gap under it).
                                  padding: EdgeInsets.only(
                                      bottom: micBar > 0
                                          ? micBar + 0.5.h
                                          : _canType
                                              ? 0
                                              : 1.h),
                                  // Nudged to sit right over the mic
                                  // button's centre.
                                  child: Transform.translate(
                                    offset: Offset(-2.w, 0),
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: SingleChildScrollView(
                                        reverse: true,
                                        child: side,
                                      ),
                                    ),
                                  ),
                                ),
                                child: widget.side,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_canType)
                      Padding(
                        padding: EdgeInsets.only(top: 0.8.h, bottom: 1.h),
                        child: _StageComposer(
                          group: widget.group,
                          controller: _commentCtrl,
                          focusNode: _commentFocus,
                          onSend: _sendComment,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The side buttons step aside while typing, so only the comments and the
/// field are left, as on a live stream.
class _HiddenWhileTyping extends StatelessWidget {
  const _HiddenWhileTyping({required this.typing, required this.child});

  final bool typing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: typing,
      child: AnimatedOpacity(
        opacity: typing ? 0 : 1,
        duration: const Duration(milliseconds: 150),
        child: child,
      ),
    );
  }
}

/// "أضف تعليقاً…" on the stage itself: no sheet to open. While the host
/// has closed the comments (40a) it says so instead.
class _StageComposer extends StatelessWidget {
  const _StageComposer(
      {required this.group,
      required this.controller,
      required this.focusNode,
      required this.onSend});

  final GroupModel group;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final pill = BoxDecoration(
      color: const Color(0xff1F2B29).withOpacity(0.94),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: Colors.white.withOpacity(0.18)),
    );
    return ValueListenableBuilder<bool>(
      valueListenable: context.read<GroupCubit>().commentsEnabled,
      builder: (context, enabled, _) {
        if (!enabled) {
          if (focusNode.hasFocus) {
            WidgetsBinding.instance
                .addPostFrameCallback((_) => focusNode.unfocus());
          }
          // Comments off stops typing only: flashes and gifts still work
          // (47a, 50a), so their buttons stay.
          return Container(
            height: 46,
            padding: const EdgeInsetsDirectional.only(start: 14, end: 5),
            decoration: pill,
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded,
                    size: 17, color: Colors.white70),
                SizedBox(width: 2.w),
                Expanded(
                  child: Text('التعليقات مغلقة',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70)),
                ),
                FlashGiftButtons(group: group, onDark: true),
              ],
            ),
          );
        }
        return Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsetsDirectional.only(start: 6, end: 5),
          decoration: pill,
          child: Row(
            children: [
              // All the comments, in the sheet.
              Tooltip(
                message: 'كل التعليقات',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => openAllComments(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Icon(Icons.chat_bubble_outline_rounded,
                        size: 19, color: Colors.white.withOpacity(0.75)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  // A tap anywhere else closes the keyboard.
                  onTapOutside: (_) => focusNode.unfocus(),
                  cursorColor: thirdColor,
                  style: TextStyle(fontSize: 14.sp, color: Colors.white),
                  decoration: InputDecoration.collapsed(
                    hintText: 'أضف تعليقاً…',
                    hintStyle: TextStyle(
                        fontSize: 14.sp, color: Colors.white.withOpacity(0.7)),
                  ),
                ),
              ),
              // Flash and gift, always here; they step aside for the send
              // button once there's something to send.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, buttons) =>
                    value.text.trim().isEmpty ? buttons! : const SizedBox(),
                child: FlashGiftButtons(group: group, onDark: true),
              ),
              // Counts as part of the field: tapping it sends, it doesn't
              // close the keyboard first. Gold and full size once there's
              // something to send.
              TextFieldTapRegion(
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    final ready = value.text.trim().isNotEmpty;
                    return Tooltip(
                      message: 'إرسال',
                      child: GestureDetector(
                        onTap: ready ? onSend : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 36,
                          height: 36,
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ready
                                ? const Color(0xffD9B25F)
                                : Colors.white.withOpacity(0.12),
                          ),
                          child: Icon(Icons.send_rounded,
                              size: 18,
                              // Points the way the text runs.
                              color: ready ? Colors.black87 : Colors.white38),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A new comment slides in from its side (the right), grows a little and
/// fades in, while the ones above move up.
class _CommentEntrance extends StatefulWidget {
  const _CommentEntrance({super.key, required this.child});

  final Widget child;

  @override
  State<_CommentEntrance> createState() => _CommentEntranceState();
}

class _CommentEntranceState extends State<_CommentEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420))
    ..forward();
  late final Animation<double> _t =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // From the side the comments sit on: the right in Arabic.
    final fromStart =
        Directionality.of(context) == TextDirection.rtl ? 28.0 : -28.0;
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
          offset: Offset(fromStart * (1 - _t.value), 0),
          child: Transform.scale(
            scale: 0.9 + 0.1 * _t.value,
            alignment: AlignmentDirectional.centerStart
                .resolve(Directionality.of(context)),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// "N تعليقات جديدة" under the list while older comments are being read;
/// a tap goes back to the newest.
class _NewCommentsPill extends StatelessWidget {
  const _NewCommentsPill({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = count == 1
        ? 'تعليق جديد'
        : count == 2
            ? 'تعليقان جديدان'
            : count <= 10
                ? '$count تعليقات جديدة'
                : '$count تعليقاً جديداً';
    return ZoomIn(
      duration: const Duration(milliseconds: 220),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.6.h),
          decoration: BoxDecoration(
            color: const Color(0xffD9B25F),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text,
                  style: Ts.bodySmall.copyWith(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: Colors.black87)),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: Colors.black87),
            ],
          ),
        ),
      ),
    );
  }
}

/// A live comment on the stage, as on a live stream: on the right, the
/// picture, then a soft see-through bubble with the name small over the
/// text, readable on any background without hiding it. A flash reads as an
/// event, in gold. Tapping it opens the commenter's profile (for hosts too:
/// the chat starts from the profile).
class _LiveComment extends StatelessWidget {
  final Comment comment;

  const _LiveComment({required this.comment});

  static const _gold = Color(0xffF2D27E);

  @override
  Widget build(BuildContext context) {
    // A flash or a gift reads as an event: a gold bubble.
    final flash = comment.isEvent;
    final cubit = context.read<GroupCubit>();
    return Padding(
      padding: EdgeInsets.only(bottom: 0.8.h),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: GestureDetector(
          onTap: () => openUserProfile(context, comment.userId),
          // 41a: a host blocks the writer with a long press, as in the
          // comments sheet.
          onLongPress: cubit.canBlockUser(comment.userId)
              ? () => GroupBlockUtils.confirmBlock(context,
                  userId: comment.userId, name: comment.userName)
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(1.2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: flash ? _gold : Colors.white.withOpacity(0.9),
                ),
                child: CommentAvatar(url: comment.userImage, radius: 16.sp),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(10, 4, 12, 5),
                  decoration: BoxDecoration(
                    color: flash
                        ? const Color(0xff3A2C0C).withOpacity(0.55)
                        : Colors.black.withOpacity(0.38),
                    // The corner by the picture is the sharp one.
                    borderRadius: const BorderRadiusDirectional.only(
                      topStart: Radius.circular(4),
                      topEnd: Radius.circular(14),
                      bottomStart: Radius.circular(14),
                      bottomEnd: Radius.circular(14),
                    ),
                    border: flash
                        ? Border.all(color: _gold.withOpacity(0.6))
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ts.bodySmall.copyWith(
                            fontSize: 15.sp,
                            height: 1.3,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w700,
                            color: flash ? _gold : Colors.white),
                      ),
                      CommentText(
                        comment: comment,
                        maxLines: 2,
                        style: Ts.bodySmall.copyWith(
                            fontSize: 15.5.sp,
                            height: 1.3,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w400,
                            color: flash
                                ? _gold.withOpacity(0.9)
                                : Colors.white.withOpacity(0.9)),
                        receiverStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xffFFE08A)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
