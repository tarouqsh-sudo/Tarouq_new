import 'package:tarouq/app/global/widgets/presence_dot.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/chats/cubits/chat_cubit.dart';
import 'package:tarouq/app/features/chats/models/chat_model.dart';
import 'package:tarouq/app/features/chats/models/message_model.dart';
import 'package:tarouq/core/services/socket_service.dart';
import 'package:tarouq/app/features/chats/view/local/message_bubble.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart' as emoji;
import 'package:flutter/foundation.dart' as foundation;
import 'package:flutter/cupertino.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/date_util.dart';
import 'package:tarouq/core/utils/dependencies.dart';

class ConversationScreen extends StatefulWidget {
  static const String routeName = '/ConversationScreen';
  final Chat? existingChat;
  final String? receiverId;
  final String? receiverName;
  final String? receiverImage;

  const ConversationScreen({
    super.key,
    this.existingChat,
    this.receiverId,
    this.receiverName,
    this.receiverImage,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode focusNode = FocusNode();
  bool emojiShowing = false;
  UserModel? currentUser;

  /// Typing: `typing:start` at most every 3 s while typing, stop after 3 s
  /// idle, on send and on clear (the server times out after 6 s).
  DateTime? _lastTypingStart;
  Timer? _typingIdle;

  String get _peerId =>
      widget.existingChat?.receiverId ?? widget.receiverId ?? '';
  late ChatCubit? chatCubit;
  StreamSubscription<SocketErrorCode>? _openErrors;

  // Connection status variables
  late Timer _connectionCheckTimer;
  bool _isConnected = false;
  bool _showConnectionAnimation = false;
  late AnimationController _connectionAnimationController;

  @override
  void initState() {
    super.initState();
    chatCubit = context.read<ChatCubit>();
    currentUser = context.read<ProfileCubit>().getCachedUser();

    // Setup connection animation controller
    _connectionAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    // Before openChat: its joinChat can be refused right away.
    _openErrors = chatCubit!.openChatErrors.listen(_onOpenChatError);
    chatCubit!.openChat(_peerId,
        knownChat: widget.existingChat,
        peerName: widget.receiverName,
        peerImage: widget.receiverImage);
    _messageController.addListener(_onTextChanged);
    _setupScrollListener();

    // Check connection status periodically
    _connectionCheckTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final socketRepo = chatCubit!.socketRepo;
      final newConnectionStatus = socketRepo.isConnected;

      // If we just got connected, show the animation
      if (newConnectionStatus && !_isConnected) {
        setState(() {
          _showConnectionAnimation = true;
          _connectionAnimationController.reset();
          _connectionAnimationController.forward().then((_) {
            setState(() {
              _showConnectionAnimation = false;
            });
          });
        });
      }

      // Update connection status
      if (newConnectionStatus != _isConnected) {
        setState(() {
          _isConnected = newConnectionStatus;
        });
      }
    });
  }

  /// 38a: the server refused to open this conversation. A user who
  /// doesn't exist (deleted account, stale push): say so and close, rather
  /// than leave an empty screen where Send does nothing.
  void _onOpenChatError(SocketErrorCode code) {
    if (!mounted) return;
    if (code != SocketErrorCode.notFound) {
      AppSnackbars.showSnackBar(
          context, 'حدث خطأ في الخادم، حاول مرة أخرى', redColor);
      return;
    }
    AppSnackbars.showSnackBar(context, 'المستخدم غير موجود', redColor);
    final route = ModalRoute.of(context);
    if (route == null) return;
    if (route.isCurrent) {
      Navigator.of(context).pop();
    } else {
      // Something opened on top meanwhile: close only this screen.
      Navigator.of(context).removeRoute(route);
    }
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    if (text.length > ChatCubit.maxMessageLength) {
      AppSnackbars.showSnackBar(
          context, 'الرسالة أطول من ٤٠٠٠ حرف', primaryColor);
      return;
    }
    _stopTyping();
    chatCubit!.send(text);
    _messageController.clear();
  }

  void _onTextChanged() {
    if (_messageController.text.trim().isEmpty) return _stopTyping();
    final now = DateTime.now();
    if (_lastTypingStart == null ||
        now.difference(_lastTypingStart!) > const Duration(seconds: 3)) {
      chatCubit!.typingStart();
      _lastTypingStart = now;
    }
    _typingIdle?.cancel();
    _typingIdle = Timer(const Duration(seconds: 3), _stopTyping);
  }

  void _stopTyping() {
    _typingIdle?.cancel();
    if (_lastTypingStart == null) return;
    _lastTypingStart = null;
    chatCubit!.typingStop();
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      final chatId = chatCubit!.state.openChat?.id;
      if (chatId != null &&
          _scrollController.position.pixels ==
              _scrollController.position.maxScrollExtent &&
          chatCubit!.state.messagesHasReachedMax[chatId] == false) {
        chatCubit!.fetchOlderMessages(chatId);
      }
    });
  }

  int? get _receiverId =>
      widget.existingChat?.receiver.id ?? int.tryParse(widget.receiverId ?? '');

  /// The peer as the open chat has them: kept current by `user:updated`
  /// (39a). Until the chat opens, what the screen was opened with.
  ChatUser? _peer(ChatState state) {
    final chat = state.openChat;
    return chat != null && chat.receiverId == _peerId ? chat.receiver : null;
  }

  Widget _buildReceiverAvatar(ChatUser? peer) {
    final receiverId = _receiverId;
    final image = peer?.image ??
        widget.existingChat?.receiver.image ??
        widget.receiverImage;
    return Padding(
      padding: EdgeInsetsDirectional.only(end: 4.w),
      child: GestureDetector(
        onTap: receiverId == null
            ? null
            : () => openUserProfile(context, receiverId),
        child: receiverId == null
            ? AppCachedImage(url: image, isCircular: true, radius: 18.sp)
            : WithPresence(
                userId: receiverId.toString(),
                initialOnline: widget.existingChat?.receiver.isOnline,
                dotSize: 11,
                child: AppCachedImage(
                    url: image, isCircular: true, radius: 18.sp),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final peer = context.select<ChatCubit, ChatUser?>((c) => _peer(c.state));
    return CustomScaffold(
      withAppbar: true,
      titleAppbar: (peer?.name.isNotEmpty ?? false)
          ? peer!.name
          : widget.existingChat?.receiverName ?? widget.receiverName ?? '',
      // The name opens the profile, like the picture beside it.
      onTitleTap: _receiverId == null
          ? null
          : () => openUserProfile(context, _receiverId),
      // "متصل الآن", or when they were last online (chat-last-seen).
      subtitleAppbar: _receiverId == null
          ? null
          : LastSeenText(
              userId: _receiverId.toString(),
              initialOnline: widget.existingChat?.receiver.isOnline,
              initialLastSeenAt: widget.existingChat?.receiver.lastSeenAt,
            ),
      actionsAppBar: [_buildReceiverAvatar(peer)],
      body: BlocBuilder<ChatCubit, ChatState>(
        builder: (context, state) {
          final chat = state.openChat;
          final messages =
              chat == null ? const <Message>[] : state.messages[chat.id] ?? [];
          final hasReachedMax =
              chat == null || (state.messagesHasReachedMax[chat.id] ?? true);
          final isTyping = chat != null && state.typing[chat.id] == true;

          if (state.messagesStatus == Status.loading && messages.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      padding: EdgeInsets.only(
                        left: 16,
                        right: 16,
                        top: 16,
                        bottom: emojiShowing
                            ? 340
                            : 100, // Add padding for emoji picker
                      ),
                      itemCount: messages.length +
                          (!hasReachedMax &&
                                  state.messagesStatus == Status.loading
                              ? 1
                              : 0),
                      itemBuilder: (context, index) {
                        if (index == messages.length) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(8.0),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        final message = messages[index];
                        final isMe =
                            message.senderId == currentUser!.id.toString();

                        return MessageBubble(
                          message: message.message,
                          isMe: isMe,
                          // getTimeAgo(message.createdAt ??
                          time: getTimeAgo(message.createdAt ?? DateTime.now()),
                          // People come from the server copy, not the phone.
                          senderImage: message.sender.image,
                          status: isMe ? message.status : null,
                          onFailedTap: () => _onFailedTap(message),
                        );
                      },
                    ),
                  ),
                ],
              ),
              Positioned(
                bottom: emojiShowing ? 0 : 2.h,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    if (isTyping)
                      Padding(
                        padding: EdgeInsets.only(bottom: 0.8.h),
                        child: Text(
                          '${chat.receiverName} يكتب الآن…',
                          style: TextStyle(
                              color: primaryColor, fontSize: 14.sp),
                        ),
                      ),
                    Container(
                      width: 100.w,
                      padding: EdgeInsets.symmetric(horizontal: 5.w),
                      child: CupertinoTextField.borderless(
                        focusNode: focusNode,
                        controller: _messageController,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.grey[300]!),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        placeholder: 'ادخل الرسالة هنا...',
                        prefix: IconButton(
                          onPressed: () {
                            setState(() {
                              emojiShowing = !emojiShowing;
                              if (emojiShowing) {
                                focusNode.unfocus();
                              }
                            });
                          },
                          icon: const Icon(Icons.emoji_emotions_outlined),
                        ),
                        suffix: Builder(
                          builder: (context) {
                            final isConnected =
                                chatCubit!.socketRepo.isConnected;

                            if (!isConnected) {
                              return InkWell(
                                onTap: () {
                                  // Logged in on another device: take the
                                  // session back here (the outbox then
                                  // sends what was typed meanwhile).
                                  if (SocketService.instance.status ==
                                      SocketStatus.replaced) {
                                    SocketService.instance.useHere();
                                    return;
                                  }
                                  AppSnackbars.showSnackBar(
                                      context,
                                      "جاري استعادة الاتصال\n الرجاء التأكد من جودة الشبكة",
                                      primaryColor);
                                },
                                child: Padding(
                                  padding:
                                      EdgeInsets.symmetric(horizontal: 2.w),
                                  child: CircleAvatar(
                                    backgroundColor:
                                        primaryColor.withOpacity(0.8),
                                    child: const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white),
                                    ),
                                  ),
                                ),
                              );
                            } else if (_showConnectionAnimation) {
                              return AnimatedBuilder(
                                animation: _connectionAnimationController,
                                builder: (context, child) {
                                  return Opacity(
                                    opacity: 1 -
                                        _connectionAnimationController.value,
                                    child: Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 2.w),
                                      child: const CircleAvatar(
                                        backgroundColor: primaryColor,
                                        child: Icon(Icons.check,
                                            color: Colors.white),
                                      ),
                                    ),
                                  );
                                },
                              );
                            } else {
                              return GestureDetector(
                                onTap: _sendMessage,
                                child: Padding(
                                  padding: EdgeInsets.all(5),
                                  child: CircleAvatar(
                                    backgroundColor: primaryColor,
                                    child: Center(
                                      child: Image.asset(AppAssets.sendMessage),
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: 1.h),
                    Offstage(
                      offstage: !emojiShowing,
                      child: SizedBox(
                        width: 100.w,
                        child: emoji.EmojiPicker(
                          textEditingController: _messageController,
                          config: emoji.Config(
                            height: 256,
                            checkPlatformCompatibility: true,
                            emojiViewConfig: emoji.EmojiViewConfig(
                              emojiSizeMax: 28 *
                                  (foundation.defaultTargetPlatform ==
                                          TargetPlatform.iOS
                                      ? 1.20
                                      : 1.0),
                            ),
                            viewOrderConfig: const emoji.ViewOrderConfig(
                              top: emoji.EmojiPickerItem.categoryBar,
                              middle: emoji.EmojiPickerItem.emojiView,
                              bottom: emoji.EmojiPickerItem.searchBar,
                            ),
                            skinToneConfig: const emoji.SkinToneConfig(),
                            categoryViewConfig:
                                const emoji.CategoryViewConfig(),
                            bottomActionBarConfig: emoji.BottomActionBarConfig(
                              enabled: false,
                              backgroundColor: Colors.white.withOpacity(0.7),
                              buttonColor: primaryColor,
                            ),
                            searchViewConfig: const emoji.SearchViewConfig(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _onEmojiSelected(String emoji) {
    _messageController.text += emoji;
  }

  /// A message the server refused: send again or delete it.
  void _onFailedTap(Message message) {
    if (message.status != MessageStatus.failed) return;
    showModalBottomSheet(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.refresh),
              title: const Text('إعادة الإرسال'),
              onTap: () {
                Navigator.pop(sheet);
                chatCubit!.retry(message);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('حذف الرسالة'),
              onTap: () {
                Navigator.pop(sheet);
                chatCubit!.discard(message);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _openErrors?.cancel();
    // Leave chat when screen is disposed
    _stopTyping();
    chatCubit!.closeChat();
    _messageController.dispose();
    _scrollController.dispose();
    focusNode.dispose();
    _connectionCheckTimer.cancel();
    _connectionAnimationController.dispose();
    super.dispose();
  }
}
