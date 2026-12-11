import 'package:tarouq/app/global/widgets/live_group_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/user_role_flag.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/app/features/group/utils/group_dialog_utils.dart';

import '../../../../../group/models/group_model.dart';

class GroupCard extends StatelessWidget {
  final GroupModel group;
  final int index;

  const GroupCard({super.key, required this.group, required this.index});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GestureDetector(
          onTap: () => GroupSheetUtils.openDuel(context, group),
          child: Card(
            color: whiteColor,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 1.w, vertical: 0.h),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Card(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: AppCachedImage(url: group.image),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 1.w),
                  Expanded(
                    flex: 7,
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 2.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Texts.headlineSmall(group.name,
                                  color: primaryColor,
                                  fontFamily: AppConstants.appfontFamily1),
                              const Spacer(),
                              IconButton(
                                  onPressed: () async =>
                                      await context.isGuestUser() ??
                                      context
                                          .read<GroupListCubit>()
                                          .toggleFavorite(group.id,
                                              isDelete: group.isFavorite),
                                  icon: SvgPicture.asset(
                                    group.isFavorite
                                        ? AppAssets.favoriteStar
                                        : AppAssets.unFavoriteStar,
                                    color: group.isFavorite
                                        ? primaryColor
                                        : primaryColor,
                                    height: 20,
                                  )),
                            ],
                          ),
                          // SizedBox(height: 0.5.h),
                          if (group.description != null)
                            Texts.xSmall(
                              group.description!,
                              color: primaryColor,
                              fontFamily: AppConstants.appfontFamily2,
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  SvgPicture.asset(AppAssets.group),
                                  Texts.xSmall(' ${group.membersCount} عضو',
                                      style: Ts.bodySmall.copyWith(
                                          fontFamily:
                                              AppConstants.appfontFamily2,
                                          fontSize: 10,
                                          color: primaryColor))
                                ],
                              ),
                              SizedBox(width: 2.w),
                              Row(
                                children: [
                                  SvgPicture.asset(
                                    AppAssets.privateGroup,
                                  ),
                                  Texts.xSmall(group.type.toCompetitionType,
                                      style: Ts.bodySmall.copyWith(
                                        fontSize: 10,
                                        color: primaryColor,
                                        fontFamily: AppConstants.appfontFamily2,
                                      )),
                                ],
                              ),
                              const Spacer(),
                              SmallButton(
                                  title: group.hasPrivileges ||
                                          group.isGroupPoet ||
                                          group.isJoined ||
                                          group.isFinishedPool ||
                                          group.hasKeptPoetSeat
                                      ? 'ادخل'
                                      : group.isRequested
                                          ? 'تم  الطلب'
                                          : "انضم الآن",
                                  onPressed: () async {
                                    if (await context.isGuestUser() ?? false) {
                                      return;
                                    }
                                    if (!context.mounted) return;
                                    GroupSheetUtils.openDuel(context, group);
                                  },
                                  titleFontFamily: AppConstants.appfontFamily2)
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: 1.5.h,
          start: 3.w,
          child: LiveGroupBadge(group: group),
        ),
        if (group.isCreator || group.isManager)
          Positioned(
            top: -10,
            left: 0,
            child: UserRoleFlag(text: group.isManager ? "مشرف" : 'مدير'),
          ),
      ],
    );
  }
}
