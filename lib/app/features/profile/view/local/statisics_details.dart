import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/followers_and_following/view/followers_and_following_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/routes/routing_models.dart';
import 'package:tarouq/core/styles/style.dart';

class StatisicsDetails extends StatelessWidget {
  final UserModel user;
  final bool isMyProfile;
  const StatisicsDetails(
      {super.key, required this.user, this.isMyProfile = true});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        StatisticsItem(
            onTap: () => context.go(FollowersAndFollowingScreen.routeName,
                arguments: FollowAndFollowingRouteModel(
                    tabIndex: 0, uid: isMyProfile ? null : user.id)),
            label: 'المتابعين',
            value: user.followersCount!,
            icon: Icons.person),
        StatisticsItem(
            onTap: () => context.go(FollowersAndFollowingScreen.routeName,
                arguments: FollowAndFollowingRouteModel(
                    tabIndex: 1, uid: isMyProfile ? null : user.id)),
            label: 'المتابعة',
            value: user.followingCount!,
            icon: Icons.person),
        StatisticsItem(
            onTap: () => {},
            label: 'الاعجابات',
            value: user.postsLikeCount!,
            icon: Icons.person),
        if (isMyProfile)
          StatisticsItem(
              onTap: () => {},
              label: 'عدد الجواهر',
              value: user.diamonds,
              icon: Icons.diamond),
      ],
    );
  }
}

class StatisticsItem extends StatelessWidget {
  const StatisticsItem({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });
  final void Function() onTap;
  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Texts.small('$value', color: primaryColor),
              SizedBox(width: 1.w),
              Icon(icon, size: 18, color: primaryColor),
            ],
          ),
          Texts.small(label, color: secondaryGrayColor),
        ],
      ),
    );
  }
}
