import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/view/login_screen.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

class SuccessResetPasswordScreen extends StatelessWidget {
  final bool isChangePassword;

  static const String routeName = '/SuccessResetPasswordScreen';

  const SuccessResetPasswordScreen({super.key, required this.isChangePassword});

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withAppbar: true,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(AppAssets.successMarkIcon),
            SizedBox(
              height: 3.h,
            ),
            Text(
              isChangePassword
                  ? 'تم تغيير كلمة المرور!'
                  : 'تم تعديل كلمة المرور!',
              style: Ts.headlineLarge
                  .copyWith(fontSize: 26.px, color: primaryColor),
            ),
            SizedBox(
              height: 1.h,
            ),
            Text(
              isChangePassword
                  ? 'لقد تم تغيير كلمة المرور بنجاح.'
                  : 'لقد تم تعديل كلمة المرور بنجاح.',
              style: Ts.bodySmall.copyWith(color: secondaryColor),
            ),
            SizedBox(
              height: 5.h,
            ),
            Button(
                text: isChangePassword
                    ? 'العودة لتسجيل الدخول'
                    : 'العودة للرئيسية',
                buttonHight: 6.h,
                onPressed: () {
                  if (isChangePassword) {
                    context.goUntil(LoginScreen.routeName);
                  } else {
                    context.goUntil(HomeWrapper.routeName);
                  }
                })
          ],
        ),
      ),
    );
  }
}
