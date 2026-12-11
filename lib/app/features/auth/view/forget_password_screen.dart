import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/cubits/auth_cubit/auth_cubit.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/send_code_dto.dart';
import 'package:tarouq/app/features/auth/view/verification_screen.dart';
import 'package:tarouq/app/features/auth/view/widget/footer_auth_widget.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/phone_number_validation_util.dart';
import '../../../../core/base_states/base_states.dart';
import '../../../../core/routes/routing_models.dart';
import '../../../../core/utils/app_dialogs.dart';
import '../../../../core/utils/easy_loading_config.dart';

class ForgetPasswordScreen extends StatefulWidget {
  static const String routeName = '/ForgetPasswordScreen';

  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _phoneCountryCodeController =
      TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.sendCodeStatus != current.sendCodeStatus,
      listener: (context, s) {
        s.sendCodeStatus == Status.loading ? Loader.show() : Loader.dismiss();
        switch (s.sendCodeStatus) {
          case Status.loaded:
            context.go(VerificationScreen.routeName,
                arguments: VerificationRouteModel(
                    phone: _phoneController.text,
                    phoneCode: _phoneCountryCodeController.text,
                    fromForgetPassword: true),
                replacement: true);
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
              'نسيت كلمة المرور؟',
              style: Ts.headlineLarge.copyWith(
                fontSize: 28.px,
                color: primaryColor,
              ),
            ),
            SizedBox(
              height: 2.h,
            ),
            Text(
              'لا تقلق! يرجى إدخال عنوان البريد الإلكتروني المرتبط بحسابك.',
              style: Ts.bodySmall.copyWith(
                fontSize: 16.px,
                color: secondaryColor,
              ),
            ),
            SizedBox(
              height: 8.h,
            ),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InputField(
                    formContext: context,
                    controller: _phoneController,
                    suffixImage: AppAssets.phoneIcon,
                    keyboardType: TextInputType.phone,
                    label: 'رقم الهاتف',
                    hintText: 'أدخل رقم الهاتف',
                    validator: (value) => validatePhoneNumber(
                        value, _phoneCountryCodeController.text),
                    onCountryChanged: (String countryDialCode) {
                      _phoneCountryCodeController.text = countryDialCode;
                    },
                  ),
                  SizedBox(
                    height: 4.h,
                  ),
                  Button(
                    text: 'أرسل لي الكود',
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        context.read<AuthCubit>().sendCode(
                              SendCodeDto(
                                phone: _phoneController.text,
                                phoneCode: _phoneCountryCodeController.text,
                              ),
                            );
                      }
                    },
                    buttonHight: 6.h,
                    buttonWidth: double.infinity,
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 36.h,
            ),
            FooterAuthWidget(
              isLoginAction: true,
              customDesc: 'هل تتذكر كلمة المرور؟',
              customOnTap: () {
                context.pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
