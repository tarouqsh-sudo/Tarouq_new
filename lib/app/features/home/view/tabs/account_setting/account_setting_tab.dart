import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/view/contact_info_screen.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/auth/view/reset_password_screen.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/view/switch_role_screen.dart';
import 'package:tarouq/app/features/profile/view/update_profile_screen.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';

import '../../../../../../core/routes/routing_models.dart';
import '../../../../app_configuration/view/configuration_screen.dart';
import '../../../../group/view/create_group_screen.dart';
import '../../../../withdraw/view/withdraw_request_screen.dart';
import 'local/account_section_widget.dart';
import 'model/account_section_item_model.dart';

class AccountSettingTab extends StatefulWidget {
  const AccountSettingTab({super.key});

  @override
  State<AccountSettingTab> createState() => _AccountSettingTabState();
}

class _AccountSettingTabState extends State<AccountSettingTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CustomScaffold(
      isOutsideHome: false,
      withAppbar: true,
      centerTitleAppBar: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            height: 2.h,
          ),
          Texts.headlineLarge(
            'اعدادات الحساب',
            color: primaryColor,
          ),
          SizedBox(
            height: 3.h,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 7.w),
            child: Container(
              height: 1,
              width: double.infinity,
              color: sevenColor,
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(
                  top: 7.w, bottom: 10.h, left: 4.w, right: 4.w),
              children: [
                AccountSectionWidget(
                  titleSection: 'الحساب',
                  accountSectionItemsList: [
                    AccountSectionItemModel(
                      title: 'تعديل الحساب',
                      iconImage: AppAssets.personNotFillIcon,
                      //TODO: fix null issue
                      onTap: () => context.go(UpdateProfileScreen.routeName),
                    ),
                    AccountSectionItemModel(
                      title: context
                                  .read<ProfileCubit>()
                                  .getCachedUser()
                                  ?.accountRole ==
                              'poet'
                          ? 'التحويل إلى حساب مستخدم'
                          : 'التحويل إلى حساب شاعر',
                      iconImage: AppAssets.personNotFillIcon,
                      onTap: () => context.go(SwitchRoleScreen.routeName),
                    ),
                    AccountSectionItemModel(
                      title: 'تعديل كلمة المرور',
                      iconImage: AppAssets.updatePasswordIcon,
                      onTap: () {
                        context.go(ResetPasswordScreen.routeName);
                      },
                    ),
                    AccountSectionItemModel(
                      title: 'إنشاء مجموعة',
                      iconImage: AppAssets.createIcon,
                      onTap: () {
                        context.go(CreateGroupScreen.routeName,
                            arguments: false);
                      },
                    ),
                    AccountSectionItemModel(
                      title: 'الاشعارات',
                      iconImage: AppAssets.notificationIcon,
                      onTap: () => context.go(NotificationScreen.routeName),
                    ),
                    // AccountSectionItemModel(
                    //   title: 'طلب سحب رصيد',
                    //   iconImage: AppAssets.withdrawIcon,
                    //   onTap: () {
                    //     context.go(WithdrawRequestScreen.routeName);
                    //   },
                    // ),
                  ],
                ),
                SizedBox(
                  height: 2.h,
                ),
                AccountSectionWidget(
                  titleSection: 'الدعم و حول التطبيق',
                  accountSectionItemsList: [
                    AccountSectionItemModel(
                      title: 'مساعدة',
                      iconImage: AppAssets.helpIcon,
                      onTap: () {
                        context.go(ContactInfoScreen.routeName);
                      },
                    ),
                    AccountSectionItemModel(
                      title: 'الشروط والاحكام',
                      iconImage: AppAssets.privacyIcon,
                      onTap: () {
                        context.go(ConfigurationScreen.routeName,
                            arguments: ConfigRouteModel(
                              title: 'الشروط والاحكام',
                              isTermsOfUse: true,
                            ));
                      },
                    ),
                    AccountSectionItemModel(
                      title: 'سياسة الخصوصية',
                      iconImage: AppAssets.privacyIcon,
                      onTap: () {
                        context.go(ConfigurationScreen.routeName,
                            arguments: ConfigRouteModel(
                              title: 'سياسة الخصوصية',
                              isPrivacyPolicy: true,
                            ));
                      },
                    ),
                    AccountSectionItemModel(
                      title: 'حول التطبيق',
                      iconImage: AppAssets.termsIcon,
                      onTap: () {
                        context.go(ConfigurationScreen.routeName,
                            arguments: ConfigRouteModel(
                              title: 'حول التطبيق',
                              isAboutUs: true,
                            ));
                      },
                    ),
                  ],
                ),
                SizedBox(
                  height: 2.h,
                ),
                AccountSectionWidget(
                  titleSection: 'اضافات اخرى',
                  accountSectionItemsList: [
                    AccountSectionItemModel(
                      colorTitleAndIcon: redColor,
                      title: 'حذف الحساب',
                      iconImage: AppAssets.deleteIcon,
                      onTap: () {
                        AppDialogs.generalDialog(context,
                            title: "حذف الحساب؟",
                            contentText: 'هل انت متأكد من حذف الحساب؟',
                            firstButtonText: 'نعم. حذف',
                            firstButtonFunc: () =>
                                context.read<AppWrapperCubit>().deleteAccount(),
                            secondButtonText: 'لا. الغاء',
                            icon: SvgPicture.asset(AppAssets.delete));
                      },
                    ),
                  ],
                ),
                SizedBox(
                  height: 4.h,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
