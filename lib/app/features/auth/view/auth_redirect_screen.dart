import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/view/login_screen.dart';
import 'package:tarouq/app/features/auth/view/register_screen.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_enums.dart';

class AuthRedirectScreen extends StatelessWidget {
  static const String routeName = '/AuthRedirectScreen';

  const AuthRedirectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withGradientBackground: true,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          AspectRatio(
            aspectRatio: 1 / 0.85,
            child: Opacity(
              opacity: .63,
              child: Image.asset(
                AppAssets.onBoardingBackgroundImage3,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                height: 3.h,
              ),
              Image.asset(
                AppAssets.fillLogo,
                width: 87,
                height: 87,
              ),
              SizedBox(
                height: 0.5.h,
              ),
              Text(
                'TAROUQ',
                style: Ts.bodyLarge.copyWith(color: primaryColor),
              ),
              SizedBox(
                height: 4.h,
              ),
              Button(
                text: 'تسجيل الدخول',
                buttonHight: 6.h,
                onPressed: () {
                  context.go(LoginScreen.routeName);
                },
              ),
              SizedBox(
                height: 2.h,
              ),
              Button(
                text: 'إنشاء حساب مستخدم',
                buttonColor: whiteColor,
                borderColor: secondaryColor,
                textColor: primaryColor,
                boarderWidth: 1,
                buttonHight: 6.h,
                onPressed: () {
                  context.go(RegisterScreen.routeName,
                      arguments: AccountRole.user);
                },
              ),
              SizedBox(
                height: 2.h,
              ),
              Button(
                text: 'إنشاء حساب شاعر',
                buttonHight: 6.h,
                buttonColor: whiteColor,
                borderColor: secondaryColor,
                textColor: primaryColor,
                boarderWidth: 1,
                onPressed: () {
                  context.go(RegisterScreen.routeName,
                      arguments: AccountRole.poet );
                },
              ),
              SizedBox(
                height: 4.5.h,
              ),
              TextButton(
                  onPressed: () => context.goUntil(HomeWrapper.routeName),
                  child: Text(
                    'المتابعة كضيف',
                    style: Ts.bodyMedium.copyWith(
                        color: blackColor,
                        decoration: TextDecoration.underline,
                        decorationColor: blackColor),
                  ))
            ],
          ),
        ],
      ),
    );
  }
}
