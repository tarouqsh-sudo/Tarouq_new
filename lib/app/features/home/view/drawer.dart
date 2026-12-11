import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/local/drawe_item_widget.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/logout_dto.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/subscription/view/subscription_plans_screen.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app_wrapper.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';

import '../../../../core/styles/style.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../../core/utils/easy_loading_config.dart';
import '../../../../main.dart';
import '../../../global/widgets/button.dart';

class CustomDrawer extends StatefulWidget {
  const CustomDrawer({super.key});

  @override
  State<CustomDrawer> createState() => _CustomDrawerState();
}

class _CustomDrawerState extends State<CustomDrawer> {
  // UserModel? user;
  int isSelected = 0;

  changeSelection(int index) {
    setState(() {
      isSelected = index;
    });
  }

  @override
  void initState() {
    // user = context.read<ProfileCubit>().getCachedUser();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final user = state.profile ?? context.read<ProfileCubit>().getCachedUser();
        final subscription = user?.currentSubscription;
        final isPoet = user?.accountRole == 'poet';
        final isAppleReviewAccount = user?.isAppleReviewAccount ?? false;
        return SizedBox(
          width: 75.3.w,
          child: Drawer(
            backgroundColor: sixColor,
            elevation: 0,
            child: Stack(
              children: [
                Opacity(
                  opacity: .1,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PositionedDirectional(
                        start: -58.w,
                        end: 4.w,
                        child: Image.asset(
                          AppAssets.arabicDecorationUpImage,
                          height: 50.3.h,
                        ),
                      ),
                      PositionedDirectional(
                        bottom: 0,
                        start: -58.w,
                        end: 4.w,
                        child: Image.asset(
                          AppAssets.arabicDecorationDownImage,
                          height: 50.3.h,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    SizedBox(
                      height: 3.h,
                    ),
                    Image.asset(
                      AppAssets.appLogo,
                      width: 160.w,
                      height: 60,
                    ),
                    SizedBox(height: 3.h),
                    ...AppConstants.drawerItemList.map(
                      (item) => DrawerItemWidget(
                        drawerItemModel: item,
                        index: AppConstants.drawerItemList.indexOf(item),
                        isActive: isSelected ==
                            AppConstants.drawerItemList.indexOf(item),
                        onPress: () async {
                          if (item.nextScreen != null &&
                              ModalRoute.of(context)?.settings.name ==
                                  item.nextScreen) {
                            //we are on same route so we shouldn't push it again
                            Scaffold.of(context).closeDrawer();
                          } else {
                            final isProtectedRoute = [
                              'الاشعارات',
                              'الملف الشخصي'
                            ].contains(item.title);

                            if (isProtectedRoute &&
                                await context.isGuestUser() == true) {
                              //we are on protected route and user is guest so we shouldn't do anything
                              return;
                            }
                            setState(() {
                              isSelected =
                                  AppConstants.drawerItemList.indexOf(item);
                            });
                            if (item.nextScreen != null) {
                              Future.delayed(
                                const Duration(milliseconds: 1000),
                                () {
                                  Scaffold.of(context).closeDrawer();
                                  context.go(item.nextScreen!,
                                      arguments: item.arguments);
                                },
                              );
                            }
                          }
                        },
                      ),
                    ),
                    SizedBox(height: 4.h),
                    BlocBuilder<AppWrapperCubit, AppWrapperCubitState>(
                        builder: (context, state) {
                      print(state.userState);
                      return Visibility(
                        visible: state.userState == UserState.userAuthenticated,
                        child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4.w),
                            child: Button(
                                text: 'الخروج',
                                onPressed: () async =>
                                    await context.isGuestUser() ??
                                    AppDialogs.generalDialog(context,
                                        title: "تسجيل الخروج؟",
                                        contentText:
                                            "هل انت متأكد من تسجيل الخروج؟",
                                        firstButtonFunc: () => context
                                            .read<AppWrapperCubit>()
                                            .logout(LogoutDto()),
                                        firstButtonText: "نعم. تسجيل الخروج",
                                        secondButtonText: "لا. الغاء"),
                                buttonHight: 6.h)),
                      );
                    }),
                    if (isPoet && subscription != null && !isAppleReviewAccount) ...[
                      SizedBox(height: 1.h),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4.w),
                        child: Container(
                          width: 80.w,
                          decoration: BoxDecoration(
                              // color: primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6)),
                          child: InkWell(
                            onTap: () =>
                                context.go(SubscriptionPlansScreen.routeName),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Texts.headlineSmall(
                                    'الاشتراك الحالي: الباقة ${subscription.name}',
                                    color: primaryColor),
                                SizedBox(height: 1.h),
                                Texts.small(
                                  'تاريخ البدء: ${_date(subscription.startDate)}',
                                ),
                                Texts.small(
                                  'تاريخ الانتهاء: ${_date(subscription.endDate)}',
                                ),
                                if (user!.needsSubscription)
                                  Text('انتهت الصلاحية, انقر للتجديد',
                                      style: TextStyle(
                                          fontSize: 15.sp,
                                          color: Colors.red,
                                          fontStyle: FontStyle.italic))
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

String _date(DateTime? date) =>
    date == null ? '-' : DateFormat('yyyy/MM/dd').format(date);
