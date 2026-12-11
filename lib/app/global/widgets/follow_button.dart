import 'package:flutter/material.dart';

import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/app/global/widgets/small_button_with_icon.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_enums.dart';

class FollowButton extends StatelessWidget {
  final void Function() onPressed;
  final FollowStatus followStatus;
  final bool secondStyle;
  const FollowButton({
    super.key,
    required this.followStatus,
    required this.onPressed,
    this.secondStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    return followStatus == FollowStatus.pending
        ? secondStyle
            ? SmallButtonWithIcon(
                title: 'قيد الانتظار',
                onPressed: () => showUnfollowSheet(context))
            : SmallButton(
                withBorder: true,
                primaryStyle: false,
                title: 'قيد الانتظار',
                onPressed: () => showUnfollowSheet(context))
        : secondStyle
            ? SmallButtonWithIcon(
                title: followStatus == FollowStatus.accepted
                    ? 'إلغاء المتابعة'
                    : 'متابعة',
                onPressed: () => onPressWithGuestCheck(context))
            : SmallButton(
                withBorder: true,
                primaryStyle: false,
                title: followStatus == FollowStatus.accepted
                    ? 'إلغاء المتابعة'
                    : 'متابعة',
                onPressed: () => onPressWithGuestCheck(context));
  }

  onPressWithGuestCheck(BuildContext context) async {
    await context.isGuestUser() ?? onPressed();
  }

  Future<dynamic> showUnfollowSheet(BuildContext context) async {
    return await context.isGuestUser() ??
        showModalBottomSheet(
            context: context,
            builder: (_) {
              return Padding(
                padding: const EdgeInsets.all(8.0),
                child: InkWell(
                  onTap: () {
                    context.pop();
                    onPressed();
                  },
                  child: ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Texts.small('الغاء طلب المتابعة')),
                ),
              );
            });
  }
}

  // PopupMenuButton<int>(
              //   padding: EdgeInsets.zero,
              //   menuPadding: EdgeInsets.zero,
              //   onSelected: (item) => {onPressed()},
              //   itemBuilder: (context) => [
              //     const PopupMenuItem<int>(
              //         value: 0, child: Text('الغاء الطلب'))
              //   ],
              //   child: Container(
              //     alignment: Alignment.centerRight,
              //     child: Icon(Icons.more_vert),
              //   ),
              // ),