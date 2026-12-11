import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/cubits/auth_cubit/auth_cubit.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/change_password_dto.dart';
import 'package:tarouq/app/features/auth/view/success_reset_password_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/models/dto/update_passwrod_dto.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/routes/routing_models.dart';
import 'package:tarouq/core/styles/style.dart';

import '../../../../core/base_states/base_states.dart';
import '../../../../core/utils/app_dialogs.dart';
import '../../../../core/utils/easy_loading_config.dart';

class ResetPasswordScreen extends StatefulWidget {
  static const String routeName = '/ResetPasswordScreen';
  final ChangePasswordRouteModel? changePasswordRouteModel;

  const ResetPasswordScreen({super.key, this.changePasswordRouteModel});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmOrOldPasswordController =
      TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.changePassword != current.changePassword,
      listener: (context, s) {
        s.changePassword == Status.loading ? Loader.show() : Loader.dismiss();
        switch (s.changePassword) {
          case Status.loaded:
            context.goUntil(SuccessResetPasswordScreen.routeName,
                arguments: true);
          case Status.failed:
            AppDialogs.failedDialog(context, networkError: s.e!);
            break;
          default:
        }
      },
      child: BlocListener<ProfileCubit, ProfileState>(
        listenWhen: (previous, current) =>
            previous.updatePasswordStatus != current.updatePasswordStatus,
        listener: (context, s) {
          s.updatePasswordStatus == Status.loading
              ? Loader.show()
              : Loader.dismiss();
          switch (s.updatePasswordStatus) {
            case Status.loaded:
              context.goUntil(SuccessResetPasswordScreen.routeName,
                  arguments: false);
            case Status.failed:
              AppDialogs.failedDialog(context, networkError: s.error!);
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
                widget.changePasswordRouteModel != null
                    ? 'إنشاء كلمة مرور جديدة'
                    : 'تعديل كلمة المرور',
                style: Ts.headlineLarge.copyWith(
                  fontSize: 28.px,
                  color: primaryColor,
                ),
              ),
              SizedBox(
                height: 2.h,
              ),
              Text(
                'يجب أن تكون كلمة المرور الجديدة فريدة من نوعها عن تلك المستخدمة سابقًا.',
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
                      controller: _passwordController,
                      showEye: true,
                      obsecure: true,
                      label: 'كلمة المرور الجديدة',
                      hintText: 'أدخل كلمة المرور الجديدة',
                      valMessage: 'حقل كلمة السر الجديدة يجب أن لايكون فارغاً',
                    ),
                    SizedBox(
                      height: 3.h,
                    ),
                    InputField(
                      formContext: context,
                      controller: _confirmOrOldPasswordController,
                      showEye: true,
                      obsecure: true,
                      label: widget.changePasswordRouteModel != null
                          ? 'تأكيد كلمة المرور'
                          : 'كلمة المرور القديمة',
                      hintText: widget.changePasswordRouteModel != null
                          ? 'أدخل تأكيد كلمة المرور'
                          : 'أدخل كلمة المرور القديمة',
                      valMessage: widget.changePasswordRouteModel != null
                          ? 'حقل تأكيد كلمة المرور يجب أن لايكون فارغاً'
                          : 'حقل كلمة المرور القديمة يجب أن لايكون فارغاً',
                    ),
                    SizedBox(
                      height: 8.h,
                    ),
                    Button(
                      text: 'إعادة تعيين كلمة المرور',
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          if (widget.changePasswordRouteModel != null) {
                            context.read<AuthCubit>().changePassword(
                                  ChangePasswordDto(
                                    customToken: widget
                                        .changePasswordRouteModel!.tempToken,
                                    password: _passwordController.text,
                                    confirmPassword:
                                        _confirmOrOldPasswordController.text,
                                  ),
                                );
                          } else {
                            context.read<ProfileCubit>().updatePassword(
                                UpdatePasswordDto(
                                    newPassword: _passwordController.text,
                                    oldPassword:
                                        _confirmOrOldPasswordController.text));
                          }
                        }
                      },
                      buttonHight: 6.h,
                      buttonWidth: double.infinity,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
