import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/local/group_avatar.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/widgets/invite_suggestions.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/divider_with_centered_text.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/utils/app_enums.dart';

class Poet {
  final int id;
  final String username;
  final bool isReferee;

  Poet({required this.id, required this.username, required this.isReferee});
}

class InviteBottomSheet extends StatefulWidget {
  final String title;
  final GroupModel group;
  final InvitedUserRole inviteUserRole;

  const InviteBottomSheet({
    super.key,
    required this.title,
    required this.group,
    required this.inviteUserRole,
  });

  @override
  State<InviteBottomSheet> createState() => _InviteBottomSheetState();
}

class _InviteBottomSheetState extends State<InviteBottomSheet> {

  /// Closes the sheet, then opens the person's profile.
  void _openProfile(int? userId) {
    context.pop();
    openUserProfile(context, userId);
  }

  @override
  Widget build(BuildContext context) {
    List<StatelessWidget> poets = switch (widget.inviteUserRole) {
      InvitedUserRole.manager => widget.group.groupManagers
              ?.map((user) => GroupAvatar(
                  padding: EdgeInsets.symmetric(horizontal: 2.5.w),
                  username: user.userName ?? '',
                  imageUrl: user.userImage,
                  isBottomSheet: true,
                  onTap: () => _openProfile(user.id),
                  // Only the owner removes managers (the red badge); never
                  // the owner.
                  showRemoveButton:
                      context.read<GroupCubit>().canRemoveManager(user),
                  onRemove: () {
                    context
                        .read<GroupCubit>()
                        .removeMember(user.id!, InvitedUserRole.manager);
                    context.pop();
                  }))
              .toList() ??
          [],
      InvitedUserRole.poet => widget.group.databaseGroupPoets
              ?.map((poet) => GroupAvatar(
                  padding: EdgeInsets.symmetric(horizontal: 2.5.w),
                  username: poet.userName ?? '',
                  imageUrl: poet.userImage,
                  isBottomSheet: true,
                  // Hosts too: the chat starts from the profile.
                  onTap: () => _openProfile(poet.id),
                  // Removed with the red badge.
                  showRemoveButton:
                      context.read<GroupCubit>().canRemovePoet(poet),
                  onRemove: () {
                    context
                        .read<GroupCubit>()
                        .removeMember(poet.id!, InvitedUserRole.poet);
                    context.pop();
                  }))
              .toList() ??
          [],
      InvitedUserRole.user => [], // Users don't show in avatar list
    };

    // Who is already in this role, under the search while nothing is typed.
    final current = poets.isEmpty
        ? null
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 2.h),
              const DividerWithCenteredText(text: 'الحاليون'),
              SizedBox(height: 1.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: poets,
                ),
              ),
            ],
          );

    return BottomSheet(
      constraints: BoxConstraints(minHeight: 30.h),
      onClosing: () {},
      builder: (BuildContext context) {
        return AnimatedPadding(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color.fromRGBO(172, 198, 196, 0.01).withOpacity(.1),
                  const Color(0xff135D59).withOpacity(0.5),
                ],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 2.h),
                  Texts.medium("دعوة ${widget.title}"),
                  SizedBox(height: 2.h),
                  // 35: search by id, @username or name, and invite from
                  // the matching rows. The sheet stays open after an
                  // invite, so several people can be invited.
                  InviteSuggestions(
                    groupId: widget.group.id,
                    role: widget.inviteUserRole,
                    onOpenProfile: _openProfile,
                    whenEmpty: current,
                  ),
                  SizedBox(height: 3.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
