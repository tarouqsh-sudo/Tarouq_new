import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/auth/cubits/auth_cubit/auth_cubit.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/login_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/register_dto.dart';
import 'package:tarouq/app/features/auth/view/verification_screen.dart';
import 'package:tarouq/app/features/auth/view/widget/footer_auth_widget.dart';
import 'package:tarouq/app/features/auth/view/widget/or_auth_widget.dart';
import 'package:tarouq/app/features/auth/view/widget/social_button_widget.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/date_util.dart';
import 'package:tarouq/core/utils/phone_number_validation_util.dart';
import '../../../../core/database/models/user_model.dart';
import '../../../../core/routes/routing_models.dart';
import '../../../../core/utils/app_dialogs.dart';
import '../../../../core/utils/easy_loading_config.dart';
import '../../../global/widgets/custom_drop_down.dart';
import '../../../global/widgets/input_field.dart';
import '../../../global/widgets/username_field.dart';
import '../../app_configuration/models/config_model.dart';

class RegisterScreen extends StatefulWidget {
  static const String routeName = '/RegisterScreen';
  final AccountRole accountRole;

  const RegisterScreen({super.key, required this.accountRole});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  bool isPoet = false;
  RegisterDto registerDto = RegisterDto();

  @override
  void initState() {
    if (widget.accountRole == AccountRole.poet) {
      context.read<ConfigCubit>().fetchConfig();
    }
    registerDto.accountRole = widget.accountRole;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.registerStatus != current.registerStatus,
      listener: (context, s) {
        s.registerStatus == Status.loading ? Loader.show() : Loader.dismiss();
        switch (s.registerStatus) {
          case Status.loaded:
            if (s.authenticationData?.token != null) {
              context.read<AppWrapperCubit>().userAuthenticated();
              final user = s.authenticationData!.user;
              user.accountRole == 'poet'
                  ? context.handlePoetSubscription(user)
                  : context.goUntil(HomeWrapper.routeName);
            } else {
              context.go(
                VerificationScreen.routeName,
                arguments: VerificationRouteModel(
                    phone: registerDto.phone!,
                    phoneCode: registerDto.phoneCode!,
                    fromForgetPassword: false),
              );
            }
          case Status.failed:
            if (s.e!.accountNeedsVerification &&
                registerDto.phone != null &&
                registerDto.phoneCode != null) {
              AppDialogs.showAccountVerificationRequiredDialog(
                context,
                contentText: s.e!.backendError?.errorsString ??
                    s.e!.backendError?.message,
                onVerify: () => context.go(
                  VerificationScreen.routeName,
                  arguments: VerificationRouteModel(
                    phone: registerDto.phone!,
                    phoneCode: registerDto.phoneCode!,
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
            Text(
              'مرحبا!  سجل لتبدأ رحتك...!',
              style: Ts.headlineLarge.copyWith(
                fontSize: 28.px,
                color: primaryColor,
              ),
            ),
            SizedBox(
              height: 3.h,
            ),
            Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InputField(
                      formContext: context,
                      suffixImage: AppAssets.personIcon,
                      keyboardType: TextInputType.text,
                      label: 'الاسم الكامل',
                      hintText: 'اكتب اسمك الكامل',
                      valMessage: 'حقل الاسم الكامل يجب أن لا يكون فارغاً',
                      onChange: (String value) {
                        value.isNotEmpty
                            ? registerDto.name = value
                            : registerDto.name = null;
                      },
                    ),
                    SizedBox(height: 3.h),
                    UsernameField(
                      onChanged: (value) => registerDto.username = value,
                    ),
                    if (widget.accountRole == AccountRole.poet)
                      _poetFormRegister(),
                    _generalFormRegister()
                  ],
                )),
            SizedBox(
              height: 4.h,
            ),
            Button(
              text: 'إنشاء حساب',
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  context.read<AuthCubit>().register(registerDto);
                }
              },
              buttonHight: 6.h,
            ),
            SizedBox(
              height: 4.h,
            ),
            if (widget.accountRole != AccountRole.poet)
              const OrAuthWidget(isLogin: false),
            if (widget.accountRole != AccountRole.poet)
              SizedBox(
                height: 4.h,
              ),
            // if (widget.accountRole != AccountRole.poet)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // SocialButtonWidget(
                //     iconImage: AppAssets.tiktokIcon, onTap: () {}),
                // SocialButtonWidget(
                //     iconImage: AppAssets.googleIcon, onTap: () {}),
                // SocialButtonWidget(
                //   iconImage: AppAssets.xIcon,
                //   onTap: () => context
                //       .read<AuthCubit>()
                //       .registerWithTwitter(TwitterLoginDto(
                //         accountRole: widget.accountRole,
                //         isRegister: true,
                //       )),
                // ),
              ],
            ),
            SizedBox(
              height: 4.h,
            ),
            const FooterAuthWidget(isLoginAction: true),
            SizedBox(height: 7.h),
          ],
        ),
      ),
    );
  }

  Widget _generalFormRegister() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          suffixImage: AppAssets.phoneIcon,
          keyboardType: TextInputType.phone,
          label: 'رقم الهاتف',
          hintText: 'أدخل رقم الهاتف',
          validator: (value) =>
              validatePhoneNumber(value, registerDto.phoneCode ?? ''),
          onCountryChanged: (String countryDialCode) {
            countryDialCode.isNotEmpty
                ? registerDto.phoneCode = countryDialCode
                : registerDto.phoneCode = null;
          },
          onChange: (String value) {
            value.isNotEmpty
                ? registerDto.phone = value
                : registerDto.phone = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          showEye: true,
          obsecure: true,
          label: 'كلمة المرور',
          hintText: 'أدخل كلمة المرور',
          valMessage: 'حقل كلمة المرور يجب أن لا يكون فارغاُ',
          onChange: (String value) {
            value.isNotEmpty
                ? registerDto.password = value
                : registerDto.password = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          showEye: true,
          obsecure: true,
          label: 'تأكيد كلمة المرور',
          hintText: 'أدخل تأكيد كلمة المرور',
          valMessage: 'حقل تأكيد كلمة المرور يجب أن لا يكون فارغاً',
          onChange: (String value) {
            value.isNotEmpty
                ? registerDto.passwordConfirmation = value
                : registerDto.passwordConfirmation = null;
          },
        ),
      ],
    );
  }

  Widget _poetFormRegister() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 3.h,
        ),
        BlocBuilder<ConfigCubit, ConfigState>(
          builder: (context, state) {
            return CustomDropDown<Specialization>(
              label: 'التخصص',
              list: state.configStatus == Status.loaded
                  ? state.config!.poetSpecializations ?? []
                  : [],
              hint: 'اختر تخصصك الشعري',
              selectedItems: <Specialization>[],
              isMultiSelect: true,
              onSelectItem: (List<Specialization> specializationList) {
                if (specializationList.isNotEmpty) {
                  registerDto.poetSpecializationId = List<int>.from(
                      specializationList.map((item) => item.id).toList());
                } else {
                  registerDto.poetSpecializationId = null;
                }
              },
            );
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          suffixImage: AppAssets.featherIcon,
          keyboardType: TextInputType.text,
          valMessage: 'حقل اللقب الأدبي يجب أن لا يكون فارغاً',
          label: 'اللقب الأدبي',
          hintText: 'اكتب لقبك الأدبي',
          onChange: (String value) {
            value.isNotEmpty
                ? registerDto.literaryTitle = value
                : registerDto.literaryTitle = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          suffixImage: AppAssets.featherIcon,
          label: 'السيرة الذاتية',
          valMessage: 'حقل السيرة الذاتية يجب أن لا يكون فارغاً',
          hintText: 'اكتب لمحة عن سيرتك الذاتية',
          multiLine: true,
          onChange: (String value) {
            value.isNotEmpty
                ? registerDto.biography = value
                : registerDto.biography = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          suffixImage: AppAssets.homeIcon,
          label: 'مكان الاقامة',
          valMessage: 'حقل مكان الإقامة يجب أن لا يكون فارغاً',
          hintText: 'اكتب مكان الإقامة',
          onChange: (String value) {
            value.isNotEmpty
                ? registerDto.address = value
                : registerDto.address = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          controller: TextEditingController()
            ..text = registerDto.birthDate != null
                ? convertSimpleFormat(registerDto.birthDate!)
                : '',
          suffixImage: AppAssets.dateIcon,
          label: 'تاريخ الميلاد',
          hintText: 'أدخل تاريخ ميلادك',
          valMessage: 'حقل تاريخ الميلاد يجب أن لا يكون فارغاً',
          onTap: () {
            AppDialogs.datePickerDialog(
                    context: context,
                    selectedDate: registerDto.birthDate ?? DateTime.now(),
                    initDate: DateTime(2000))
                .then(
              (DateTime? dateTime) {
                if (dateTime != null) {
                  registerDto.birthDate = dateTime;
                } else {
                  registerDto.birthDate = null;
                }
                setState(() {});
              },
            );
          },
        ),
      ],
    );
  }
}
