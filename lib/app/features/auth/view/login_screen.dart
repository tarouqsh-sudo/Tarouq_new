import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/auth/cubits/auth_cubit/auth_cubit.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/login_dto.dart';
import 'package:tarouq/app/features/auth/view/forget_password_screen.dart';
import 'package:tarouq/app/features/auth/view/verification_screen.dart';
import 'package:tarouq/app/features/auth/view/widget/footer_auth_widget.dart';
import 'package:tarouq/app/features/auth/view/widget/or_auth_widget.dart';
import 'package:tarouq/app/features/auth/view/widget/social_button_widget.dart';
import 'package:tarouq/app/features/chats/view/chat_list_screen.dart';
import 'package:tarouq/app/features/gifts/view/gifts_screen.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/subscription/view/subscription_plans_screen.dart';
import 'package:tarouq/app/features/subscription/view/trial_info_screen.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import 'package:tarouq/core/utils/phone_number_validation_util.dart';
import 'package:twitter_login/twitter_login.dart';

import '../../../../core/routes/routing_models.dart';

class LoginScreen extends StatefulWidget {
  static const String routeName = '/LoginScreen';

  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _phoneCountryCodeController =
      TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  int _secretTapCount = 0;
  final int _requiredTapsToDisable = 3;

  // Method to handle secret taps
  void _handleSecretTap() {
    setState(() {
      _secretTapCount++;
      if (_secretTapCount >= _requiredTapsToDisable) {
        togglePhoneValidation();
        _secretTapCount = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.loginStatus != current.loginStatus,
      listener: (context, s) {
        s.loginStatus == Status.loading ? Loader.show() : Loader.dismiss();
        switch (s.loginStatus) {
          case Status.loaded:
            context.read<AppWrapperCubit>().userAuthenticated();
            if (s.authenticationData!.token != null) {
              final user = s.authenticationData!.user;
              user.accountRole == 'poet'
                  ? context.handlePoetSubscription(user)
                  : context.goUntil(HomeWrapper.routeName);
            } else {
              context.go(
                VerificationScreen.routeName,
                arguments: VerificationRouteModel(
                    phone: _phoneController.text,
                    phoneCode: _phoneCountryCodeController.text,
                    fromForgetPassword: false),
              );
            }
          case Status.failed:
            if (s.e!.accountNeedsVerification) {
              AppDialogs.showAccountVerificationRequiredDialog(
                context,
                contentText: s.e!.backendError?.errorsString ??
                    s.e!.backendError?.message,
                onVerify: () => context.go(
                  VerificationScreen.routeName,
                  arguments: VerificationRouteModel(
                    phone: _phoneController.text,
                    phoneCode: _phoneCountryCodeController.text,
                    fromForgetPassword: false,
                    autoSendCode: true,
                  ),
                ),
              );
            } else {
              AppDialogs.failedDialog(context, networkError: s.e!);
            }
            break;
          default:
        }
      },
      child: CustomScaffold(
        withAppbar: true,
        body: ListView(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
          children: [
            SizedBox(
              height: 3.h,
            ),
            // Add GestureDetector to the title for secret tap
            GestureDetector(
              onTap: _handleSecretTap,
              child: Text(
                'أهلا  بك مرة ثانية... من الجميل رؤيتك هنا.',
                style: Ts.headlineLarge.copyWith(
                  fontSize: 28.px,
                  color: primaryColor,
                ),
              ),
            ),
            SizedBox(
              height: 6.h,
            ),
            Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InputField(
                    formContext: context,
                    controller: _phoneController,
                    suffixImage: AppAssets.phoneIcon,
                    keyboardType: TextInputType.phone,
                    onCountryChanged: (String countryDialCode) {
                      _phoneCountryCodeController.text = countryDialCode;
                    },
                    label: 'رقم الهاتف',
                    hintText: 'أدخل رقم الهاتف',
                    // validator: (value) => validatePhoneNumber(
                    //     value, _phoneCountryCodeController.text),
                  ),
                  SizedBox(
                    height: 3.h,
                  ),
                  InputField(
                      formContext: context,
                      controller: _passwordController,
                      showEye: true,
                      obsecure: true,
                      label: 'كلمة المرور',
                      hintText: 'أدخل كلمة المرور',
                      valMessage: "حقل كلمة المرور يجب أن لا يكون فارغاً"),
                  TextButton(
                    onPressed: () {
                      context.go(ForgetPasswordScreen.routeName);
                    },
                    style: TextButton.styleFrom(
                        padding: EdgeInsets.only(top: 1.h),
                        minimumSize: const Size(50, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        alignment: Alignment.centerLeft),
                    child: Text(
                      'هل نسيت كلمة المرور؟',
                      style: Ts.bodySmall
                          .copyWith(fontSize: 14.px, color: fourColor),
                    ),
                  ),
                  SizedBox(
                    height: 3.h,
                  ),
                  Button(
                    text: 'تسجيل الدخول',
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        context.read<AuthCubit>().login(LoginDto(
                            phoneCode: _phoneCountryCodeController.text,
                            phone: _phoneController.text,
                            password: _passwordController.text));
                      }
                    },
                    buttonHight: 6.h,
                    buttonWidth: double.infinity,
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 5.h,
            ),
            const OrAuthWidget(isLogin: true),
            SizedBox(
              height: 4.h,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // SocialButtonWidget(
                //   iconImage: AppAssets.tiktokIcon,
                //   onTap: () => {},
                // ),
                // SocialButtonWidget(
                //   iconImage: AppAssets.googleIcon,
                //   onTap: () => context.go(ChatListScreen.routeName),
                // ),
                // SocialButtonWidget(
                //   iconImage: AppAssets.xIcon,
                //   onTap: () => context
                //       .read<AuthCubit>()
                //       .loginWithTwitter(TwitterLoginDto(isRegister: false)),
                // ),
              ],
            ),
            SizedBox(
              height: 4.h,
            ),
            const FooterAuthWidget(isLoginAction: false),
          ],
        ),
      ),
    );
  }
}
