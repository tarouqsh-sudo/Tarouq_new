import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/auth/cubits/auth_cubit/auth_cubit.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/check_code_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/send_code_dto.dart';
import 'package:tarouq/app/features/auth/view/reset_password_screen.dart';
import 'package:tarouq/app/features/subscription/view/subscription_plans_screen.dart';
import 'package:tarouq/app/features/subscription/view/trial_info_screen.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/routes/routing_models.dart';
import 'package:tarouq/core/styles/style.dart';

import '../../../../core/base_states/base_states.dart';
import '../../../../core/utils/app_dialogs.dart';
import '../../../../core/utils/easy_loading_config.dart';
import '../../home/view/home_wrapper.dart';

class VerificationScreen extends StatefulWidget {
  static const String routeName = '/VerificationScreen';

  final String phone;

  final String phoneCode;

  final bool formForgetPassword;

  /// Requests a fresh OTP as soon as the screen opens (used when we land here
  /// from a "your account needs verification" error instead of a normal flow).
  final bool autoSendCode;

  const VerificationScreen(
      {super.key,
      required this.phone,
      required this.phoneCode,
      required this.formForgetPassword,
      this.autoSendCode = false});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  Timer? _timer;
  int? _seconds = 0;
  bool isEnableVerifyButton = false;
  String? code;

  @override
  void initState() {
    super.initState();
    _startTimer();
    if (widget.autoSendCode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<AuthCubit>().sendCode(
            SendCodeDto(phone: widget.phone, phoneCode: widget.phoneCode));
      });
    }
  }

  void _startTimer() {
    _seconds = 30;
    setState(() {});
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _seconds = _seconds! - 1;
      if (_seconds == 0) {
        timer.cancel();
        _timer?.cancel();
      }
      Future.delayed(Duration.zero, () {
        setState(() {});
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    int minutes = (_seconds! / 60).truncate();
    String minutesStr = (minutes % 60).toString().padLeft(2, '0');
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.checkCodeStatus != current.checkCodeStatus ||
          previous.sendCodeStatus != current.sendCodeStatus,
      listener: (context, s) {
        s.checkCodeStatus == Status.loading ||
                s.sendCodeStatus == Status.loading
            ? Loader.show()
            : Loader.dismiss();
        switch (s.checkCodeStatus) {
          case Status.loaded:
            if (widget.formForgetPassword) {
              context.go(
                ResetPasswordScreen.routeName,
                arguments: ChangePasswordRouteModel(
                  tempToken: s.authenticationData!.token!.accessToken,
                ),
              );
            } else {
              context.read<AppWrapperCubit>().userAuthenticated();
              final user = s.authenticationData!.user;
              user.accountRole == 'poet'
                  ? context.handlePoetSubscription(user)
                  : context.goUntil(HomeWrapper.routeName);
            }
          case Status.failed:
            AppDialogs.failedDialog(context, networkError: s.e!);
            break;
          default:
        }
        switch (s.sendCodeStatus) {
          case Status.loaded:
            _startTimer();
          case Status.failed:
            AppDialogs.failedDialog(context, networkError: s.e!);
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
              height: 8.h,
            ),
            Text(
              'التحقق باستخدام OTP',
              style: Ts.headlineLarge.copyWith(
                fontSize: 28.px,
                color: primaryColor,
              ),
            ),
            SizedBox(
              height: 2.h,
            ),
            Text(
              // The number is isolated left to right (U+2066…U+2069): inside
              // Arabic text "+966501234567" otherwise shows as "966501234567+".
              'أدخل رمز التحقق الذي أرسلناه لك للتو عبر رسالة نصية على رقم هاتفك (\u2066${widget.phoneCode} ${widget.phone}\u2069).',
              style: Ts.bodySmall.copyWith(
                fontSize: 16.px,
                color: secondaryColor,
              ),
            ),
            SizedBox(
              height: 8.h,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PinCodeTextField(
                  length: 4,
                  appContext: context,
                  obscureText: false,
                  showCursor: true,
                  keyboardType: TextInputType.number,
                  animationType: AnimationType.fade,
                  pinTheme: PinTheme(
                    shape: PinCodeFieldShape.box,
                    fieldHeight: 17.w,
                    fieldWidth: 17.w,
                    borderWidth: 0.1,
                    inactiveBorderWidth: 0.8,
                    activeBorderWidth: 0.7,
                    borderRadius: BorderRadius.circular(10),
                    selectedColor: sevenColor,
                    selectedFillColor: Colors.transparent,
                    inactiveFillColor: sixColor,
                    inactiveColor: sevenColor,
                    activeColor: sixColor,
                    activeFillColor: Colors.white,
                  ),
                  animationDuration: const Duration(milliseconds: 300),
                  backgroundColor: Colors.transparent,
                  enableActiveFill: true,
                  onChanged: (String code) {
                    this.code = code;
                    if (code.length == 4) {
                      if (isEnableVerifyButton == false) {
                        isEnableVerifyButton = true;
                        setState(() {});
                        ();
                      }
                    } else {
                      if (isEnableVerifyButton == true) {
                        isEnableVerifyButton = false;
                        setState(() {});
                        ();
                      }
                    }

                    ///update verification code in cubit
                  },
                  beforeTextPaste: (text) {
                    return true;
                  },
                ),
                SizedBox(
                  height: 5.h,
                ),
                Button(
                  text: 'تأكيد',
                  buttonHight: 6.h,
                  buttonWidth: double.infinity,
                  onPressed: () {
                    if (code != null) {
                      if (isEnableVerifyButton && code!.length == 4) {
                        context.read<AuthCubit>().checkCode(
                            CheckCodeDto(
                                phone: widget.phone,
                                phoneCode: widget.phoneCode,
                                code: code!),
                            fromForgetPassword: widget.formForgetPassword);
                      }
                    }
                  },
                  buttonColor: isEnableVerifyButton ? primaryColor : sevenColor,
                  textColor: isEnableVerifyButton ? whiteColor : primaryColor,
                ),
                SizedBox(
                  height: 33.h,
                ),
                if (_seconds! <= 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Center(
                          child: Text(
                        'لم تستلم كود؟ ',
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                              color: primaryColor,
                            ),
                      )),
                      SizedBox(
                        width: 2.w,
                      ),
                      Center(
                        child: InkWell(
                          onTap: () {
                            // _startTimer();
                            context.read<AuthCubit>().sendCode(SendCodeDto(
                                phone: widget.phone,
                                phoneCode: widget.phoneCode));
                          },
                          child: Text(
                            'اعادة ارسال',
                            style:
                                Theme.of(context).textTheme.bodySmall!.copyWith(
                                      color: blackColor,
                                    ),
                          ),
                        ),
                      ),
                    ],
                  ),
                if (_seconds! > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "إعادة الإرسال بعد ",
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                              color: primaryColor,
                            ),
                      ),
                      SizedBox(
                        width: 2.w,
                      ),
                      Text(
                        '${_seconds! > 0 ? '$minutesStr:${_seconds! % 60}' : ''}'
                        ' ثانية',
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(
                              color: blackColor,
                            ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
