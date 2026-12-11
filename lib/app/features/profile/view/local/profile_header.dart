import 'package:tarouq/app/features/chats/cubits/chat_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/local/contact_us_card_widget.dart';
import 'package:tarouq/app/features/chats/view/chat_list_screen.dart';
import 'package:tarouq/app/features/gifts/view/my_gifts_received_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/local/profile_circle_button.dart';
import 'package:tarouq/app/features/profile/view/local/chat_with_user_button.dart';
import 'package:tarouq/app/features/profile/view/local/id_button.dart';
import 'package:tarouq/app/features/profile/view/profile_screen.dart';
import 'package:tarouq/app/global/widgets/custom_circle_image.dart';
import 'package:tarouq/app/global/widgets/follow_button.dart';
import 'package:tarouq/app/global/widgets/presence_dot.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/app/global/widgets/small_button_with_icon.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/app/global/widgets/username_text.dart';

class ProfileHeader extends StatelessWidget {
  final UserModel user;
  final bool isPoet;
  final bool isMyProfile;

  const ProfileHeader(
      {super.key,
      required this.user,
      required this.isPoet,
      this.isMyProfile = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 2.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          if (isMyProfile)
            ProfileCircleButton(
              title: 'الهدايا المستلمة',
              icon: SvgPicture.asset(AppAssets.gift, color: Colors.white),
              onTap: () => context.go(MyGiftsReceivedScreen.routeName),
            ),
          Expanded(
            child: Column(
              children: [
                // Another user's picture shows the online dot (38a: for
                // everyone, following or not).
                if (isMyProfile)
                  CustomCircleImage(networkImage: user.image ?? '', size: 100)
                else
                  WithPresence(
                    userId: user.id.toString(),
                    initialOnline: user.isOnline,
                    dotSize: 18,
                    inset: 6,
                    child: CustomCircleImage(
                        networkImage: user.image ?? '', size: 100),
                  ),
                Texts.headlineLarge(
                  user.name,
                  color: primaryColor,
                  style: Ts.bodyLarge.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 23,
                  ),
                ),
                if (user.username != null)
                  UsernameText(user.username!, fontSize: 14),
                if (isPoet)
                  Texts.xSmall(
                    user.poet?.literaryTitle ?? '',
                    textAlign: TextAlign.center,
                  ),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 1.w,
                  runSpacing: 0.5.h,
                  children: [
                    if (!isMyProfile)
                      FollowButton(
                          followStatus: user.status!,
                          onPressed: () =>
                              context.read<ProfileCubit>().toggleFollow(),
                          secondStyle: true),
                    // 38a: on every other profile, following or not.
                    if (!isMyProfile) ChatWithUserButton(user: user),
                    IdButton(id: user.id.toString())
                  ],
                ),
              ],
            ),
          ),
          if (isMyProfile)
            const _InboxButton(),
        ],
      ),
    );
  }
}

/// "الرسائل الواردة" with the unread chat count. The count is refreshed
/// whenever the button is shown: messages to chats we aren't in only
/// reach a connected app by push.
class _InboxButton extends StatefulWidget {
  const _InboxButton();

  @override
  State<_InboxButton> createState() => _InboxButtonState();
}

class _InboxButtonState extends State<_InboxButton> {
  @override
  void initState() {
    super.initState();
    context.read<ChatCubit>().refreshUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatCubit, ChatState>(
      buildWhen: (a, b) => a.unreadTotal != b.unreadTotal,
      builder: (context, chatState) => Badge(
        isLabelVisible: chatState.unreadTotal > 0,
        backgroundColor: Colors.red,
        // Explicit style: the app's text theme hides the default label.
        label: Text('${chatState.unreadTotal}',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                height: 1.1)),
        child: ProfileCircleButton(
          title: "الرسائل الواردة",
          icon: const Icon(Icons.email_outlined),
          onTap: () => context.go(ChatListScreen.routeName),
        ),
      ),
    );
  }
}
