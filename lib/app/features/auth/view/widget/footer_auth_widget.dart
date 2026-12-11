import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/auth/view/login_screen.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';


class FooterAuthWidget extends StatelessWidget {
  final bool isLoginAction;
  final String? customDesc;
  final void Function()? customOnTap;

  const FooterAuthWidget(
      {super.key,
      required this.isLoginAction,
      this.customDesc,
      this.customOnTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          customDesc != null
              ? customDesc!
              : !isLoginAction
                  ? 'ليس لديك حساب؟'
                  : 'أنت تملك حساب بالفعل؟',
          style: Ts.bodySmall.copyWith(color: primaryColor),
        ),
        GestureDetector(
          onTap: customOnTap ??
              () {
                isLoginAction
                    ? context.go(LoginScreen.routeName)
                    : context.goUntil(AuthRedirectScreen.routeName);
              },
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: 1.w),
            child: Text(
              !isLoginAction ? 'انشاء الآن' : 'تسجيل دخول',
              style: Ts.bodySmall.copyWith(color: blackColor),
            ),
          ),
        ),
      ],
    );
  }
}
