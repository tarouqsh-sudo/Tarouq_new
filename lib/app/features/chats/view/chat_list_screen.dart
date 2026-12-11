import 'package:tarouq/app/global/widgets/presence_dot.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/chats/cubits/chat_cubit.dart';
import 'package:tarouq/app/features/chats/models/chat_model.dart';
import 'package:tarouq/app/features/chats/view/conversation_screen.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/routes/routing_models.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/date_util.dart';
import 'package:animate_do/animate_do.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/core/utils/debouncer.dart';

class ChatListScreen extends StatefulWidget {
  static const String routeName = '/ChatListScreen';
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

// Update your ChatListScreen to use the cubit
class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final Debouncer _debouncer;

  @override
  void initState() {
    super.initState();
    _debouncer = Debouncer();

    context.read<ChatCubit>()
      ..initializeSocket()
      ..refreshListAndUnread();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();

    super.dispose();
  }

  void _handleSearch(String query) {
    _debouncer.call(() => context.read<ChatCubit>().searchChats(query));
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withAppbar: true,
      actionsAppBar: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          child: Image.asset(AppAssets.appLogo),
        )
      ],
      titleAppbar: 'الدردشات',
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 2.h),
            child: CupertinoSearchTextField(
              controller: _searchController,
              placeholder: 'ابحث',
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: primaryGrayColor),
              ),
              padding: const EdgeInsets.all(5),
              onChanged: _handleSearch,
              onSubmitted: _handleSearch,
              onSuffixTap: () {
                _searchController.clear();
                _handleSearch('');
              },
            ),
          ),
          BlocBuilder<ChatCubit, ChatState>(
            builder: (context, state) {
              return Expanded(
                child: PaginatedList<Chat>(
                  physics: AlwaysScrollableScrollPhysics(),
                  withRefresh: true,
                  state: state,
                  listType: PaginatedListType.vertical,
                  onFetch: ({bool refresh = false}) async =>
                      context.read<ChatCubit>().fetchChatsList(refresh: true),
                  itemBuilder: (_, chat, index) => ChatListTile(chat: chat),
                  loadingWidget: FadeInUp(
                    child: ShimmerWidget(
                      type: ShimmerType.listTile,
                      itemCount: 10,
                      height: 10.h,
                      width: 100.w,
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class ChatListTile extends StatelessWidget {
  final Chat chat;

  const ChatListTile({
    super.key,
    required this.chat,
  });

  static const double _avatar = 52;

  @override
  Widget build(BuildContext context) {
    final unread = chat.unreadCount > 0;
    final message = chat.lastMessage ?? '';
    return InkWell(
      onTap: () => context.go(
        ConversationScreen.routeName,
        arguments: ConversationRouteModel(existingChat: chat),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.2.h),
            child: Row(
              children: [
                // The online dot on the picture's edge.
                WithPresence(
                  userId: chat.receiverId,
                  initialOnline: chat.receiver.isOnline,
                  initialLastSeenAt: chat.receiver.lastSeenAt,
                  dotSize: 13,
                  inset: 1.5,
                  child: SizedBox.square(
                    dimension: _avatar,
                    child: AppCachedImage(
                        url: chat.receiverImage,
                        isCircular: true,
                        radius: _avatar / 2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Name, and the time on the same line.
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.receiverName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Ts.bodySmall.copyWith(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w700,
                                  color: blackColor),
                            ),
                          ),
                          if (chat.lastMessageTime != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              getTimeAgo(chat.lastMessageTime!),
                              style: Ts.bodySmall.copyWith(
                                  fontSize: 13.5.sp,
                                  fontWeight:
                                      unread ? FontWeight.w700 : null,
                                  color: unread
                                      ? primaryColor
                                      : secondaryGrayColor),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      // The last message, and the unread count.
                      Row(
                        children: [
                          if (chat.lastMessageIsMine && message.isNotEmpty)
                            Padding(
                              padding:
                                  const EdgeInsetsDirectional.only(end: 4),
                              child: Icon(
                                chat.lastMessageStatus == 'read'
                                    ? Icons.done_all
                                    : Icons.done,
                                size: 16,
                                color: chat.lastMessageStatus == 'read'
                                    ? Colors.blue
                                    : secondaryGrayColor,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              message.isEmpty ? 'لا توجد رسائل بعد' : message,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Ts.bodySmall.copyWith(
                                  fontSize: 14.sp,
                                  fontWeight:
                                      unread ? FontWeight.w600 : null,
                                  color: unread
                                      ? blackColor.withOpacity(0.85)
                                      : secondaryGrayColor),
                            ),
                          ),
                          if (unread) ...[
                            const SizedBox(width: 8),
                            _UnreadCount(count: chat.unreadCount),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // A thin line under the text, not under the picture.
          Divider(
            height: 1,
            thickness: 0.6,
            color: Colors.grey.shade300,
            indent: 4.w + _avatar + 12,
            endIndent: 4.w,
          ),
        ],
      ),
    );
  }
}

/// The unread messages of a chat, in the app's green ("99+" above 99).
class _UnreadCount extends StatelessWidget {
  final int count;
  const _UnreadCount({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: primaryColor,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textDirection: TextDirection.ltr,
        style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.0,
            fontFeatures: [FontFeature.tabularFigures()]),
      ),
    );
  }
}
