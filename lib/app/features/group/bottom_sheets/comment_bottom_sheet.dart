import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/foundation.dart' as foundation;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/comment_model.dart';
import 'package:tarouq/app/features/group/utils/block_utils.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/date_util.dart';

/// Behind other people's comments and the input field.
const _bubbleColor = Color(0xFFF1F4F3);

/// The duel's comments: a header, the list (newest at the bottom, next to
/// the input) and the input. While the host has closed the comments (40a)
/// a bar takes the input's place; the host's switch is on the duel
/// screen, beside the flashes.
class CommentsBottomSheet extends StatefulWidget {
  const CommentsBottomSheet({super.key});

  @override
  State<CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<CommentsBottomSheet> {
  final TextEditingController commentCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<GroupCubit>().fetchGroupComments(refresh: true);
  }

  @override
  void dispose() {
    commentCtrl.dispose();
    super.dispose();
  }

  void _send() {
    if (commentCtrl.text.trim().isEmpty) return;
    context.read<GroupCubit>().sendComment(commentCtrl.text);
    commentCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<GroupCubit>().currentUserId;
    // A fixed 90% of the space the sheet gets, not a
    // DraggableScrollableSheet: sharing one drag with this upside-down list
    // (newest at the bottom) made an upward swipe shrink the sheet instead
    // of scrolling. The list scrolls on its own; the sheet closes with ✕ or
    // by dragging the header down.
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: constraints.maxHeight * 0.9,
        child: _content(context, me),
      ),
    );
  }

  Widget _content(BuildContext context, int? me) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ColoredBox(
        color: Colors.white,
        child: BlocConsumer<GroupCubit, GroupState>(
          listenWhen: (previous, current) =>
              previous.addCommentStatus != current.addCommentStatus,
          listener: (context, state) {
            switch (state.addCommentStatus) {
              case Status.loaded:
                FocusManager.instance.primaryFocus?.unfocus();
                break;
              case Status.failed:
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('حدث خطأ في اضافة تعليق'),
                    backgroundColor: Colors.red,
                  ),
                );
                break;
              default:
            }
          },
          builder: (context, state) {
            final cubit = context.read<GroupCubit>();
            return Column(
              children: [
                // The host's switch is on the duel screen, beside the
                // flashes.
                const _SheetHeader(),
                Expanded(
                  // No pull-to-refresh: in this list it pulled from the
                  // bottom, and new comments arrive live anyway.
                  child: PaginatedList<Comment>(
                    withRefresh: false,
                    state: state,
                    listType: PaginatedListType.vertical,
                    reverse: true,
                    onFetch: ({bool refresh = false}) async => context
                        .read<GroupCubit>()
                        .fetchGroupComments(refresh: refresh),
                    itemBuilder: (_, comment, index) => CommentItem(
                      comment: comment,
                      isMine: comment.userId == me,
                      // 41a: a host blocks someone else with a long press.
                      onLongPress: !comment.isPending &&
                              cubit.canBlockUser(comment.userId)
                          ? () => GroupBlockUtils.confirmBlock(context,
                              userId: comment.userId, name: comment.userName)
                          : null,
                    ),
                    loadingWidget: ShimmerWidget(
                      type: ShimmerType.listTile,
                      itemCount: 10,
                      height: 10.h,
                      width: 100.w,
                    ),
                    emptyWidget: const _NoComments(),
                    padding: EdgeInsets.symmetric(
                        horizontal: 4.w, vertical: 1.5.h),
                  ),
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: cubit.commentsEnabled,
                  builder: (_, enabled, __) => enabled
                      ? _CommentComposer(controller: commentCtrl, onSend: _send)
                      : const _CommentsClosedBar(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A grab handle, the title and a close button.
class _SheetHeader extends StatelessWidget {
  const _SheetHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: 1.h),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(4.w, 0.6.h, 1.w, 0.2.h),
          child: Row(
            children: [
              const Icon(Icons.forum_rounded, color: primaryColor, size: 22),
              SizedBox(width: 2.w),
              Text(
                'التعليقات',
                style: Ts.bodySmall.copyWith(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: blackColor),
              ),
              const Spacer(),
              // 40a: the host closes or reopens the comments from here too.
              if (context.read<GroupCubit>().isHost) const _CommentsToggle(),
              IconButton(
                tooltip: 'إغلاق',
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: Colors.grey.shade200),
      ],
    );
  }
}

/// "إيقاف التعليقات" / "تفعيل التعليقات" in the header, for the host only.
class _CommentsToggle extends StatefulWidget {
  const _CommentsToggle();

  @override
  State<_CommentsToggle> createState() => _CommentsToggleState();
}

class _CommentsToggleState extends State<_CommentsToggle> {
  bool _busy = false;

  Future<void> _toggle(bool enabled) async {
    if (_busy) return;
    setState(() => _busy = true);
    await context.read<GroupCubit>().setCommentsEnabled(!enabled);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: context.read<GroupCubit>().commentsEnabled,
      builder: (context, enabled, _) {
        final color = enabled ? const Color(0xffC62828) : primaryColor;
        return TextButton.icon(
          onPressed: _busy ? null : () => _toggle(enabled),
          style: TextButton.styleFrom(
            foregroundColor: color,
            disabledForegroundColor: color.withOpacity(0.6),
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape: StadiumBorder(
                side: BorderSide(color: color.withOpacity(0.4))),
          ),
          icon: _busy
              ? SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: color))
              : Icon(
                  enabled
                      ? Icons.comments_disabled_outlined
                      : Icons.add_comment_outlined,
                  size: 18),
          label: Text(
            enabled ? 'إيقاف التعليقات' : 'تفعيل التعليقات',
            style: Ts.bodySmall.copyWith(
                fontSize: 12.5.sp,
                letterSpacing: 0,
                fontWeight: FontWeight.w700,
                color: color),
          ),
        );
      },
    );
  }
}

/// In the input's place while the host has closed the comments (40a), for
/// everyone, the host too. The list stays.
class _CommentsClosedBar extends StatelessWidget {
  const _CommentsClosedBar();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(3.w, 1.h, 3.w, 1.h),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            decoration: BoxDecoration(
              color: _bubbleColor,
              borderRadius: BorderRadius.circular(22),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 18, color: Colors.grey.shade600),
                SizedBox(width: 2.w),
                Text(
                  'التعليقات مغلقة',
                  style: Ts.bodySmall.copyWith(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// No comments yet.
class _NoComments extends StatelessWidget {
  const _NoComments();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.forum_outlined,
                  size: 36, color: primaryColor),
            ),
            SizedBox(height: 1.6.h),
            Text(
              'لا توجد تعليقات بعد',
              style: Ts.bodySmall.copyWith(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: blackColor),
            ),
            SizedBox(height: 0.6.h),
            Text(
              'كن أول من يعلّق على هذه المحاورة',
              textAlign: TextAlign.center,
              style: Ts.bodySmall
                  .copyWith(fontSize: 15.sp, color: secondaryGrayColor),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round profile picture that keeps its size while it loads.
class CommentAvatar extends StatelessWidget {
  final String url;
  final double radius;
  const CommentAvatar({super.key, required this.url, required this.radius});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: radius * 2,
      child: AppCachedImage(isCircular: true, radius: radius, url: url),
    );
  }
}

/// A comment's words. A gift line (50a) reads "أرسل 🎁 <gift> إلى
/// <receiver>", the receiver's name in [receiverStyle]; tapping the name
/// opens their profile (the rest of the row opens the sender's).
class CommentText extends StatelessWidget {
  final Comment comment;
  final TextStyle style;
  final TextStyle? receiverStyle;
  final int? maxLines;

  const CommentText(
      {super.key,
      required this.comment,
      required this.style,
      this.receiverStyle,
      this.maxLines});

  @override
  Widget build(BuildContext context) {
    final receiver = comment.receiver;
    if (!comment.isGift || receiver == null || receiver.display.isEmpty) {
      return Text(comment.displayText,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
          style: style);
    }
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: comment.giftLead),
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: GestureDetector(
            onTap: () => openUserProfile(context, receiver.id),
            child: Text(receiver.display,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.merge(receiverStyle)),
          ),
        ),
      ]),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: style,
    );
  }
}

/// One comment: the picture, then a bubble with the name, the time and the
/// text. Your own comments have a green bubble; one still being sent is
/// dimmed.
class CommentItem extends StatelessWidget {
  final Comment comment;
  final bool isMine;

  /// A host's long press on someone else's comment: block them (41a).
  final VoidCallback? onLongPress;

  const CommentItem(
      {super.key, required this.comment, this.isMine = false, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    // The picture and the name open the commenter's profile, for hosts
    // too: the chat starts from the profile.
    void openProfile() => openUserProfile(context, comment.userId);
    final time = comment.isPending
        ? 'جارٍ الإرسال…'
        : comment.createdAt == null
            ? ''
            : getTimeAgo(comment.createdAt!);

    return GestureDetector(
      onLongPress: onLongPress,
      child: Opacity(
      opacity: comment.isPending ? 0.6 : 1,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 0.7.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: openProfile,
              child: CommentAvatar(url: comment.userImage, radius: 19),
            ),
            SizedBox(width: 2.5.w),
            Flexible(
              child: Container(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 10),
                decoration: BoxDecoration(
                  color: isMine
                      ? primaryColor.withOpacity(0.13)
                      : _bubbleColor,
                  // The corner by the picture is sharp, like a speech bubble.
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(4),
                    topEnd: Radius.circular(16),
                    bottomStart: Radius.circular(16),
                    bottomEnd: Radius.circular(16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: GestureDetector(
                            onTap: openProfile,
                            child: Text(
                              comment.userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Ts.bodySmall.copyWith(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                  color: primaryColor),
                            ),
                          ),
                        ),
                        if (time.isNotEmpty) ...[
                          SizedBox(width: 2.w),
                          Text(
                            time,
                            style: Ts.bodySmall.copyWith(
                                fontSize: 13.sp, color: secondaryGrayColor),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    CommentText(
                      comment: comment,
                      style: Ts.bodySmall.copyWith(
                          fontSize: 15.sp,
                          height: 1.45,
                          // 47a/50a: a flash or gift line in the accent
                          // colour.
                          color: comment.isEvent
                              ? primaryColor
                              : blackColor.withOpacity(0.87),
                          fontStyle: comment.isEvent
                              ? FontStyle.italic
                              : FontStyle.normal),
                      receiverStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.normal),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }
}

/// A rounded field with an emoji button, and a round send button that is
/// active once there is text.
class _CommentComposer extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;

  const _CommentComposer({required this.controller, required this.onSend});

  @override
  State<_CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends State<_CommentComposer> {
  final FocusNode _focus = FocusNode();
  bool _showEmoji = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onText);
    _focus.addListener(() {
      if (_focus.hasFocus && _showEmoji) setState(() => _showEmoji = false);
    });
  }

  void _onText() {
    final hasText = widget.controller.text.trim().isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _focus.dispose();
    super.dispose();
  }

  void _toggleEmoji() {
    setState(() => _showEmoji = !_showEmoji);
    if (_showEmoji) {
      _focus.unfocus();
    } else {
      _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(3.w, 1.h, 3.w, 1.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding:
                          const EdgeInsetsDirectional.only(start: 14, end: 2),
                      decoration: BoxDecoration(
                        color: _bubbleColor,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: widget.controller,
                              focusNode: _focus,
                              minLines: 1,
                              maxLines: 4,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => widget.onSend(),
                              style: Ts.bodySmall.copyWith(
                                  fontSize: 15.sp, color: blackColor),
                              decoration: InputDecoration(
                                isCollapsed: true,
                                border: InputBorder.none,
                                hintText: 'أضف تعليقاً…',
                                hintStyle: Ts.bodySmall.copyWith(
                                    fontSize: 15.sp,
                                    color: secondaryGrayColor),
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 11),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _toggleEmoji,
                            icon: Icon(
                              _showEmoji
                                  ? Icons.keyboard_rounded
                                  : Icons.emoji_emotions_outlined,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 2.w),
                  _SendButton(enabled: _hasText, onTap: widget.onSend),
                ],
              ),
            ),
            if (_showEmoji)
              SizedBox(
                height: 256,
                child: EmojiPicker(
                  textEditingController: widget.controller,
                  config: Config(
                    height: 256,
                    checkPlatformCompatibility: true,
                    emojiViewConfig: EmojiViewConfig(
                      emojiSizeMax: 28 *
                          (foundation.defaultTargetPlatform ==
                                  TargetPlatform.iOS
                              ? 1.20
                              : 1.0),
                      noRecents: Text(
                        'لا توجد رموز مستخدمة بعد',
                        style: Ts.bodySmall.copyWith(
                            fontSize: 15.sp, color: secondaryGrayColor),
                      ),
                    ),
                    viewOrderConfig: const ViewOrderConfig(
                      top: EmojiPickerItem.categoryBar,
                      middle: EmojiPickerItem.emojiView,
                      bottom: EmojiPickerItem.searchBar,
                    ),
                    bottomActionBarConfig:
                        const BottomActionBarConfig(enabled: false),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;

  const _SendButton({required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? primaryColor : primaryColor.withOpacity(0.35),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
