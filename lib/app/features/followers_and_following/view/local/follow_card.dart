import 'package:tarouq/app/global/widgets/presence_dot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/followers_and_following/cubit/followers_and_following_cubit.dart';
import 'package:tarouq/app/features/followers_and_following/model/followers_and_following_model.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/follow_button.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/app/global/widgets/username_text.dart';

class FollowCard extends StatelessWidget {
  final FollowingDetail followDetail;
  final bool isMyProfile;
  const FollowCard({
    super.key,
    required this.currentIndex,
    required this.followDetail,
    required this.isMyProfile,
  });

  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.transparent,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        isThreeLine: false,
        contentPadding: EdgeInsets.zero,
        // The picture and the name open the person's profile.
        leading: GestureDetector(
          onTap: () => openUserProfile(context, followDetail.user.id),
          child: WithPresence(
            userId: followDetail.user.id.toString(),
            initialOnline: followDetail.user.isOnline,
            child: AppCachedImage(
                isCircular: true, url: followDetail.user.image),
          ),
        ),
        title: InkWell(
            onTap: () => openUserProfile(context, followDetail.user.id),
            child: Texts.headlineMedium(followDetail.user.name)),
        subtitle: followDetail.user.username != null
            ? Align(
                alignment: AlignmentDirectional.centerStart,
                child: UsernameText(followDetail.user.username!))
            : null,
        trailing: Visibility(
            visible: currentIndex == 1 && isMyProfile,
            child: FollowButton(
                followStatus: followDetail.status,
                onPressed: () => context
                    .read<FollowersAndFollowingCubit>()
                    .toggleFollow(followDetail.user.id))),
      ),
    );
  }
}
