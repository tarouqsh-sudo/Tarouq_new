import 'package:tarouq/app/global/widgets/live_group_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/utils/group_dialog_utils.dart';
import 'package:tarouq/app/features/home/cubit/home_cubit.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/home/view/tabs/home_tab/local/group_card_background.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/user_role_flag.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';

import '../../../../../group/models/group_model.dart';

class HorizontalGroupListItem extends StatelessWidget {
  final GroupModel group;
  const HorizontalGroupListItem(this.group, {super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: 47.w),
      child: Stack(
        children: [
          GestureDetector(
            onTap: () => GroupSheetUtils.openDuel(context, group),
            child: Stack(
              children: [
                Card(
                  elevation: 4,
                  color: primaryColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Align(
                          alignment: Alignment.centerLeft,
                          child: Image.asset(AppAssets.cardMask1,
                              fit: BoxFit.fitHeight,
                              height: 100.h,
                              width: 50.w)),
                      Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: 1.w, vertical: 0.h),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            SizedBox(height: 1.h),
                            SizedBox(
                                height: 12.h,
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                        child:
                                            GroupCardBackground(group: group)),
                                    PositionedDirectional(
                                      top: 0.8.h,
                                      start: 2.w,
                                      child: LiveGroupBadge(group: group),
                                    ),
                                  ],
                                )),
                            Expanded(
                              flex: 2,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Texts.headlineMedium(
                                    group.name,
                                    color: whiteColor,
                                    fontFamily: AppConstants.appfontFamily2,
                                  ),
                                  SizedBox(height: 0.5.h),
                                  if (group.description != null)
                                    Texts.xSmall(group.description!,
                                        color: whiteColor,
                                        fontFamily:
                                            AppConstants.appfontFamily2),
                                  Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 1.w),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            SvgPicture.asset(AppAssets.group,
                                                color: whiteColor, height: 20),
                                            SizedBox(width: 1.w),
                                            Texts.xSmall(
                                                '${group.membersCount} عضو',
                                                style: Ts.bodySmall.copyWith(
                                                    fontSize: 10,
                                                    color: whiteColor,
                                                    fontFamily: AppConstants
                                                        .appfontFamily2))
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            SvgPicture.asset(
                                                AppAssets.privateGroup,
                                                color: whiteColor,
                                                height: 20),
                                            Texts.xSmall(
                                                group.type.toCompetitionType,
                                                style: Ts.bodySmall.copyWith(
                                                    fontSize: 10,
                                                    color: whiteColor,
                                                    fontFamily: AppConstants
                                                        .appfontFamily2))
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 3.h),
                                  Button(
                                    text: group.hasPrivileges ||
                                            group.isGroupPoet ||
                                            group.isJoined ||
                                            group.isFinishedPool ||
                                            group.hasKeptPoetSeat
                                        ? 'ادخل'
                                        : group.isRequested
                                            ? "تم الطلب"
                                            : "انضم الآن",
                                    onPressed: () async {
                                      if (await context.isGuestUser() ??
                                          false) {
                                        return;
                                      }
                                      if (!context.mounted) return;
                                      GroupSheetUtils.openDuel(context, group);
                                    },
                                    buttonWidth: 35.w,
                                    buttonHight: 3.h,
                                    buttonColor: thirdGrayColor,
                                    textColor: primaryColor,
                                    textFontFamily: AppConstants.appfontFamily2,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (group.isCreator || group.isManager)
            Positioned(
              top: -10,
              left: 0,
              child: UserRoleFlag(text: group.isManager ? "مشرف" : 'مدير'),
            ),
        ],
      ),
    );
  }
}
