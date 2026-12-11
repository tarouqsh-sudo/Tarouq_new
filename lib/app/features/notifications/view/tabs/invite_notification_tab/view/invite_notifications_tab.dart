import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/app/features/notifications/view/tabs/invite_notification_tab/cubit/invite_notification_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/invite_notification_tab/model/invite_notifications_model.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/date_util.dart';

import '../../../../../../../core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/base_states/base_states.dart';

class InviteNotificationsTab extends StatefulWidget {
  const InviteNotificationsTab({super.key});

  @override
  State<InviteNotificationsTab> createState() => _InviteNotificationsTabState();
}

class _InviteNotificationsTabState extends State<InviteNotificationsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // A refused answer (e.g. 403: not the invited person, or not the owner
    // or a manager) rolls the row back; show the server's reason.
    return BlocListener<InviteNotificationCubit, InviteNotificationState>(
      listenWhen: (a, b) =>
          a.inviteRespondStatus != b.inviteRespondStatus && b.inviteRespondStatus == Status.failed,
      listener: (context, state) => AppDialogs.failedDialog(context,
          networkError: state.error,
          contentText: 'تعذر إرسال الرد، حاول مرة أخرى'),
      child: _list(),
    );
  }

  Widget _list() {
    return BlocBuilder<InviteNotificationCubit, InviteNotificationState>(
        builder: (context, state) {
      return PaginatedList<InviteModel>(
        state: state,
        withRefresh: true,
        physics: AlwaysScrollableScrollPhysics(),
        onFetch: ({bool refresh = false}) => context
            .read<InviteNotificationCubit>()
            .fetchInvitesNotifications(refresh: refresh),
        itemBuilder: (_, invite, index) => Card(
          elevation: 0,
          color: Colors.transparent,
          margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
          child: ListTile(
            isThreeLine: true,
            // The inviter's (the duel owner's) picture opens their profile.
            leading: GestureDetector(
              onTap: () => openUserProfile(context, invite.group?.user?.id),
              child: AppCachedImage(
                  isCircular: true, url: invite.group?.user?.image),
            ),
            title: Row(
              children: [
                Texts.headlineMedium(
                  invite.group!.type == 'private'
                      ? 'لديك دعوة خاصة'
                      : switch (invite.role) {
                          InvitedUserRole.manager => "طلب مشاركة كمشرف",
                          InvitedUserRole.poet => "طلب مشاركة بالحدث",
                          InvitedUserRole.user => "طلب دعوة للحضور",
                        },
                ),
                const Spacer(),
                Texts.small(getTimeAgo(invite.createdAt!),
                    fontFamily: AppConstants.appfontFamily2),
              ],
            ),
            dense: true,
            contentPadding: const EdgeInsets.all(0),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Texts.small(
                    switch (invite.role) {
                      InvitedUserRole.manager =>
                        "دعوة للمشاركة كمشرف بالمحاورة الشعرية ضمن ${invite.group!.name}",
                      InvitedUserRole.poet =>
                        "دعوة للمشاركة بالمحاورة الشعرية ضمن ${invite.group!.name}",
                      InvitedUserRole.user =>
                        "دعوة لحضور المحاورة الشعرية ضمن ${invite.group!.name}",
                    },
                    color: secondaryGrayColor,
                    fontFamily: AppConstants.appfontFamily2),
                switch (invite.status) {
                  FollowStatus.pending => Row(
                      children: [
                        SmallButton(
                            title: 'رفض',
                            onPressed: () => context
                                .read<InviteNotificationCubit>()
                                .handleRespondToInvite(
                                    invite.groupId!, false, invite.role),
                            primaryStyle: false),
                        SizedBox(width: 2.w),
                        SmallButton(
                            title: 'قبول',
                            onPressed: () => context
                                .read<InviteNotificationCubit>()
                                .handleRespondToInvite(
                                    invite.groupId!, true, invite.role)),
                      ],
                    ),
                  FollowStatus.accepted => SmallButton(
                      title: 'تم قبول الدعوة انقر للدخول',
                      onPressed: () =>
                          clearAndPushGroupScreen(context, invite.groupId!),
                      primaryStyle: false,
                      withBorder: true),
                  FollowStatus.rejected => SmallButton(
                      title: 'تم رفض الدعوة',
                      onPressed: () => (),
                      primaryStyle: false,
                      withBorder: true),
                  FollowStatus.requested => SmallButton(
                      title: 'تم ارسال الطلب',
                      onPressed: () => () => context.go(GroupScreen.routeName,
                          arguments: invite.groupId!),
                      primaryStyle: false,
                      withBorder: true)
                },
              ],
            ),
          ),
        ),
      );
    });
  }

  void clearAndPushGroupScreen(BuildContext context, int groupId) {
    print('[clearAndPushGroupScreen] Called with groupId: $groupId');
    // Pop the current screen (NotificationScreen)
    Navigator.of(context).pop();
    // Now, check the top route
    bool replaced = false;
    Navigator.of(context).popUntil((route) {
      print('[clearAndPushGroupScreen] After pop, checking route: ${route.settings.name}');
      if (route.settings.name == GroupScreen.routeName) {
        // Replace the GroupScreen
        Navigator.of(context).pushReplacementNamed(
          GroupScreen.routeName,
          arguments: groupId,
        );
        print('[clearAndPushGroupScreen] Replaced previous GroupScreen with new one for groupId: $groupId');
        replaced = true;
        return true;
      }
      return true;
    });
    if (!replaced) {
      // If previous was not GroupScreen, just push
      Navigator.of(context).pushNamed(
        GroupScreen.routeName,
        arguments: groupId,
      );
      print('[clearAndPushGroupScreen] Previous was not GroupScreen. Pushed new GroupScreen for groupId: $groupId');
    }
  }
}


// separatorBuilder: (BuildContext context, int index) {
//           return Divider(color: primaryGrayColor, indent: 25, endIndent: 25);
//         },





// Slidable(
//           startActionPane: ActionPane(
//             extentRatio: 0.3,
//             motion: const ScrollMotion(),
//             children: [
//               SlidableAction(
//                   padding: EdgeInsets.zero,
//                   onPressed: (context) {},
//                   backgroundColor: sevenColor,
//                   foregroundColor: blackColor,
//                   icon: Icons.delete,
//                   label: 'حذف'),
//             ],
//           ),
//           endActionPane: ActionPane(
//             extentRatio: 0.3,
//             motion: const ScrollMotion(),
//             children: [
//               SlidableAction(
//                   padding: EdgeInsets.zero,
//                   onPressed: (context) {},
//                   backgroundColor: primaryColor,
//                   foregroundColor: whiteColor,
//                   icon: Icons.check,
//                   label: 'مقروء'),
//             ],
//           ),
//           child:
//            Card(
//             elevation: 0,
//             color: Colors.transparent,
//             margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//             child: 
//             ListTile(
//                 isThreeLine: true,
//                 leading: AppCachedImage(
//                     isCircular: true, url: invite.group!.user!.image),
//                 title: Texts.headlineMedium('لديك دعوة خاصة'),
//                 subtitle: Texts.small(
//                     'دعاك الشاعر ${invite.group!.user!.name} الى مجموعته الخاصة بالمحاورة الشعرية'
//                     // 'دعاك الشاعر الى مجموعته الخاصة بالمحاورة الشعرية',
//                     ,
//                     color: secondaryGrayColor,
//                     fontFamily: AppConstants.appfontFamily2),
//                 trailing: Texts.small(getTimeAgo(invite.createdAt!),
//                     fontFamily: AppConstants.appfontFamily2)),
//           ),
//         ),