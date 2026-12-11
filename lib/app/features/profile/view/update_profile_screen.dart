import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/models/dto/update_profile_dto.dart';
import 'package:tarouq/app/global/widgets/custom_circle_image.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import '../../../../core/base_states/base_states.dart';
import '../../../../core/styles/style.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/utils/app_dialogs.dart';
import '../../../../core/utils/date_util.dart';
import '../../../../core/utils/easy_loading_config.dart';
import '../../../global/widgets/custom_drop_down.dart';
import '../../../global/widgets/input_field.dart';
import '../../../global/widgets/username_field.dart';
import '../../../global/widgets/texts.dart';
import '../../app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';

class UpdateProfileScreen extends StatefulWidget {
  static const String routeName = '/UpdateProfileScreen';

  const UpdateProfileScreen({super.key});

  @override
  State<UpdateProfileScreen> createState() => _UpdateProfileScreenState();
}

class _UpdateProfileScreenState extends State<UpdateProfileScreen> {
  UpdateProfileDto updateProfileDto = UpdateProfileDto();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _phoneCountryCodeController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<ConfigCubit>().fetchConfig();
    final user = context.read<ProfileCubit>().getCachedUser();
    if (user != null) {
      _phoneController.text = user.phone ?? '';
      _phoneCountryCodeController.text = user.phoneCode ?? '+966';
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneCountryCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
        listenWhen: (previous, current) =>
            previous.updateProfileStatus != current.updateProfileStatus,
        listener: (context, s) {
          s.updateProfileStatus == Status.loading
              ? Loader.show()
              : Loader.dismiss();
          switch (s.updateProfileStatus) {
            case Status.failed:
              // 39a: a picture the server refuses gets a clear message.
              final rejected = updateProfileDto.image != null &&
                  (s.error?.imageRejected ?? false);
              AppDialogs.failedDialog(context,
                  networkError: rejected ? null : s.error,
                  contentText: rejected
                      ? CustomDioException.imageRejectedMessage
                      : 'حدث خطأ، حاول مرة أخرى');
              break;
            default:
          }
        },
        builder: (context, state) {
          final user = context.read<ProfileCubit>().getCachedUser();
          // The role comes from account_role: the poet profile stays after
          // switching to user. Role changes go through switch-role.
          updateProfileDto.accountRole = user?.accountRole == 'poet'
              ? AccountRole.poet
              : AccountRole.user;
          updateProfileDto.language = user?.language;
          final isPoet =
              updateProfileDto.accountRole == AccountRole.poet &&
                  user?.poet != null;
          return CustomScaffold(
            withAppbar: true,
            withNavBar: true,
            body: SingleChildScrollView(
              // The nav bar floats over the body: 8% of the screen plus the
              // phone's bottom safe area (Navbar). Leave room for all of it,
              // so "حفظ التغييرات" is never under the bar.
              padding: EdgeInsets.only(
                  bottom: 8.h + MediaQuery.of(context).padding.bottom + 3.h,
                  top: 3.h),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: CustomCircleImage(
                      networkImage: user!.image ?? '',
                      size: 100,
                      onSelectImage: (File? image) {
                        updateProfileDto.image = image;
                      },
                      // 39a: "no picture" (the placeholder everywhere).
                      onRemoveImage: () => updateProfileDto.removeImage = true,
                    ),
                  ),
                  SizedBox(
                    height: 1.h,
                  ),
                  Texts.headlineLarge(user.name,
                      color: primaryColor,
                      style: Ts.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                          fontSize: 23)),
                  SizedBox(
                    height: 2.h,
                  ),
                  Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6.w),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            _generalForm(user),
                            if (isPoet) _poetForm(user)
                          ],
                        ),
                      )),
                  SizedBox(
                    height: 3.h,
                  ),
                  Button(
                    text: 'حفظ التغييرات',
                    buttonHight: 6.5.h,
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        context
                            .read<ProfileCubit>()
                            .updateProfile(updateProfileDto);
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        });
  }

  Widget _generalForm(UserModel profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 3.h,
        ),
        InputField(
          initValue: profile.name,
          formContext: context,
          suffixImage: AppAssets.personIcon,
          keyboardType: TextInputType.text,
          label: 'الاسم الكامل',
          hintText: 'اكتب اسمك الكامل',
          valMessage: 'حقل الاسم الكامل يجب أن لايكون فارغاً',
          onChange: (String value) {
            value.isNotEmpty
                ? updateProfileDto.name = value
                : updateProfileDto.name = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        UsernameField(
          initialValue: profile.username,
          onChanged: (value) => updateProfileDto.username = value,
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          controller: _phoneController,
          suffixImage: AppAssets.phoneIcon,
          keyboardType: TextInputType.phone,
          label: 'رقم الهاتف',
          hintText: 'أدخل رقم الهاتف',
          valMessage: 'حقل رقم الهاتف يجب أن لا يكون فارغاً',
          // The saved code: the picker started at +966 and reported it,
          // overwriting a +971 user's code here and in the update.
          initDialCode: _phoneCountryCodeController.text,
          onCountryChanged: (String countryDialCode) {
            _phoneCountryCodeController.text = countryDialCode;
            updateProfileDto.phoneCode = countryDialCode;
          },
          onChange: (String value) {
            value.isNotEmpty
                ? updateProfileDto.phone = value
                : updateProfileDto.phone = null;
          },
        ),
      ],
    );
  }

  Widget _poetForm(UserModel profile) {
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
              selectedItems: profile.poet!.specializations,
              isMultiSelect: true,
              // A changed choice is always sent, an empty one too: the
              // server keeps the specializations when the field is left
              // out, and clears them with [] (39a reply).
              onSelectItem: (List<Specialization> specializationList) {
                updateProfileDto.poetSpecializationId = List<int>.from(
                    specializationList.map((item) => item.id).toList());
              },
            );
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          initValue: profile.poet!.literaryTitle,
          formContext: context,
          suffixImage: AppAssets.featherIcon,
          keyboardType: TextInputType.text,
          valMessage: 'حقل اللقب الأدبي يجب أن لايكون فارغاً',
          label: 'اللقب الأدبي',
          hintText: 'اكتب لقبك الأدبي',
          onChange: (String value) {
            value.isNotEmpty
                ? updateProfileDto.literaryTitle = value
                : updateProfileDto.literaryTitle = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          initValue: profile.poet!.biography,
          formContext: context,
          suffixImage: AppAssets.featherIcon,
          label: 'السيرة الذاتية',
          valMessage: 'حقل السيرة الذاتية يجب أن لايكون فارغاً',
          hintText: 'اكتب لمحة عن سيرتك الذاتية',
          multiLine: true,
          onChange: (String value) {
            value.isNotEmpty
                ? updateProfileDto.biography = value
                : updateProfileDto.biography = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          initValue: profile.poet!.address,
          formContext: context,
          suffixImage: AppAssets.homeIcon,
          label: 'مكان الاقامة',
          valMessage: 'حقل مكان الإقامة يجب أن لايكون فارغاً',
          hintText: 'اكتب مكان الإقامة',
          onChange: (String value) {
            value.isNotEmpty
                ? updateProfileDto.address = value
                : updateProfileDto.address = null;
          },
        ),
        SizedBox(
          height: 3.h,
        ),
        InputField(
          formContext: context,
          controller: TextEditingController()
            ..text = updateProfileDto.birthDate != null
                ? convertSimpleFormat(updateProfileDto.birthDate!)
                : profile.poet!.birthDate != null
                    ? convertSimpleFormat(profile.poet!.birthDate!)
                    : '',
          suffixImage: AppAssets.dateIcon,
          label: 'تاريخ الميلاد',
          hintText: 'أدخل تاريخ ميلادك',
          valMessage: 'حقل تاريخ الميلاد يجب أن لايكون فارغاً',
          onTap: () {
            AppDialogs.datePickerDialog(
                    context: context,
                    selectedDate: updateProfileDto.birthDate ?? DateTime.now(),
                    initDate: DateTime(2000))
                .then(
              (DateTime? dateTime) {
                if (dateTime != null) {
                  updateProfileDto.birthDate = dateTime;
                } else {
                  updateProfileDto.birthDate = null;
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
