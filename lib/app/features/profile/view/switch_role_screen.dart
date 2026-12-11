import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/cubit/switch_role_cubit.dart';
import 'package:tarouq/app/features/profile/models/switch_role_model.dart';
import 'package:tarouq/app/features/subscription/view/subscription_plans_screen.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_drop_down.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/date_util.dart';
import 'package:tarouq/core/utils/dependencies.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';

/// Switch the account between user and poet (`POST /profile/switch-role`).
/// The target is the role the account doesn't have now.
class SwitchRoleScreen extends StatelessWidget {
  static const String routeName = '/SwitchRoleScreen';

  const SwitchRoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SwitchRoleCubit(getIt(), getIt()),
      child: const _SwitchRoleView(),
    );
  }
}

class _SwitchRoleView extends StatefulWidget {
  const _SwitchRoleView();

  @override
  State<_SwitchRoleView> createState() => _SwitchRoleViewState();
}

class _SwitchRoleViewState extends State<_SwitchRoleView> {
  late final UserModel? _user = context.read<ProfileCubit>().getCachedUser();
  late final bool _toPoet = _user?.accountRole != 'poet';
  late final SwitchRoleDto _dto =
      SwitchRoleDto(_toPoet ? AccountRole.poet : AccountRole.user);
  late final TextEditingController _birthDate = TextEditingController(
      text: _user?.poet?.birthDate != null
          ? convertSimpleFormat(_user!.poet!.birthDate!)
          : '');

  /// The poet profile is kept after switching to user; a specialization is
  /// required only when it has none.
  bool get _needsSpecialization =>
      _user?.poet?.specializations.isEmpty ?? true;

  /// Back to poet with a saved poet profile that has a specialization: the
  /// server needs nothing else (fields not sent keep their saved values),
  /// so switch at once instead of showing the form again.
  late final bool _autoSwitch = _toPoet && !_needsSpecialization;

  /// The form: always, except while an automatic switch runs. Shown again
  /// if it fails, so the user can retry.
  late bool _showForm = !_autoSwitch;

  @override
  void initState() {
    super.initState();
    if (_toPoet) context.read<ConfigCubit>().fetchConfig();
    if (_autoSwitch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<SwitchRoleCubit>().switchRole(_dto);
      });
    }
  }

  @override
  void dispose() {
    _birthDate.dispose();
    super.dispose();
  }

  void _submit() {
    if (_toPoet) {
      if (_needsSpecialization &&
          (_dto.poetSpecializationId?.isEmpty ?? true)) {
        AppSnackbars.showSnackBar(
            context, 'اختر تخصصاً شعرياً واحداً على الأقل', Colors.red);
        return;
      }
      context.read<SwitchRoleCubit>().switchRole(_dto);
      return;
    }
    final cubit = context.read<SwitchRoleCubit>();
    AppDialogs.generalDialog(
      context,
      title: 'التحويل إلى حساب مستخدم',
      // The server removes nobody: we leave the duel / queue ourselves, and
      // a poet leaving a running duel stops it for everyone.
      contentText: cubit.inPoetPlace
          ? 'ستخرج من المحاورة أو من البحث عن محاورة عشوائية، وإذا كانت المحاورة جارية فستتوقف لجميع الشعراء. لن يُحذف ملفك كشاعر. هل تريد المتابعة؟'
          : 'لن يُحذف ملفك كشاعر، ويمكنك العودة إليه لاحقاً. هل تريد المتابعة؟',
      firstButtonText: 'نعم، تحويل',
      firstButtonFunc: () {
        context.pop();
        cubit.switchRole(_dto);
      },
      secondButtonText: 'إلغاء',
      secondButtonFunc: () => context.pop(),
    );
  }

  Future<void> _onSwitched(SwitchRoleResult result) async {
    context.read<ProfileCubit>().updateCachedUser(result.user);
    if (result.trialGranted) {
      await AppDialogs.successDialog(context,
          contentText: 'تم تحويل حسابك إلى شاعر وبدأت فترتك التجريبية المجانية.',
          buttonText: 'حسناً',
          buttonFunc: () => context.pop());
    }
    var openPlans = result.requiresSubscription;
    // Back to user with a subscription that keeps billing: offer the
    // screen where it can be cancelled.
    if (!_toPoet && result.subscriptionActive && mounted) {
      await AppDialogs.generalDialog(
        context,
        title: 'اشتراكك ما زال فعالاً',
        contentText:
            'تم تحويل حسابك إلى مستخدم. اشتراكك ما زال فعالاً وسيستمر تجديده حتى تلغيه.',
        firstButtonText: 'إدارة الاشتراك',
        firstButtonFunc: () {
          openPlans = true;
          context.pop();
        },
        secondButtonText: 'حسناً',
        secondButtonFunc: () => context.pop(),
      );
    }
    if (!mounted) return;
    context.goUntil(HomeWrapper.routeName);
    if (openPlans) context.go(SubscriptionPlansScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SwitchRoleCubit, SwitchRoleState>(
      listener: (context, state) {
        state.status == Status.loading ? Loader.show() : Loader.dismiss();
        if (state.status == Status.loaded && state.result != null) {
          _onSwitched(state.result!);
        } else if (state.status == Status.failed) {
          if (!_showForm) setState(() => _showForm = true);
          final refreshed = state.refreshedUser;
          if (refreshed != null) {
            // 409: the role had already changed (e.g. on another device).
            context.read<ProfileCubit>().updateCachedUser(refreshed);
          }
          AppDialogs.failedDialog(context,
              networkError: state.error,
              contentText: 'تعذر تحويل الحساب، حاول مرة أخرى',
              buttonFunc: refreshed == null
                  ? null
                  : () {
                      context.pop();
                      context.goUntil(HomeWrapper.routeName);
                    });
        }
      },
      child: CustomScaffold(
        withAppbar: true,
        withNavBar: true,
        titleAppbar: _toPoet ? 'التحويل إلى شاعر' : 'التحويل إلى مستخدم',
        body: !_showForm
            ? Center(
                child: Texts.small('جارٍ التحويل إلى حساب شاعر…',
                    color: primaryColor),
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(7.w, 3.h, 7.w, 12.h),
                children: [
                  Texts.small(
                    _toPoet
                        ? 'كشاعر يمكنك المشاركة في المحاورات والانضمام إليها كشاعر. قد يلزمك اشتراك شاعر بعد التحويل.'
                        : 'كمستخدم تتابع المحاورات وتشارك كجمهور فقط. يبقى ملفك كشاعر محفوظاً.',
                    color: primaryColor,
                  ),
                  if (_toPoet) ..._poetFields(),
                  SizedBox(height: 4.h),
                  Button(
                    text: _toPoet
                        ? 'تحويل إلى حساب شاعر'
                        : 'تحويل إلى حساب مستخدم',
                    buttonHight: 6.5.h,
                    onPressed: _submit,
                  ),
                ],
              ),
      ),
    );
  }

  List<Widget> _poetFields() {
    final poet = _user?.poet;
    return [
      SizedBox(height: 3.h),
      BlocBuilder<ConfigCubit, ConfigState>(
        builder: (context, state) => CustomDropDown<Specialization>(
          label: _needsSpecialization ? 'التخصص' : 'التخصص (اختياري)',
          list: state.configStatus == Status.loaded
              ? state.config!.poetSpecializations ?? []
              : [],
          hint: 'اختر تخصصك الشعري',
          selectedItems: poet?.specializations ?? <Specialization>[],
          isMultiSelect: true,
          onSelectItem: (list) =>
              _dto.poetSpecializationId = list.map((e) => e.id).toList(),
        ),
      ),
      SizedBox(height: 3.h),
      InputField(
        formContext: context,
        initValue: poet?.literaryTitle,
        suffixImage: AppAssets.featherIcon,
        label: 'اللقب الأدبي (اختياري)',
        hintText: 'اكتب لقبك الأدبي',
        validator: (_) => null,
        onChange: (v) => _dto.literaryTitle = v.isEmpty ? null : v,
      ),
      SizedBox(height: 3.h),
      InputField(
        formContext: context,
        initValue: poet?.biography,
        suffixImage: AppAssets.featherIcon,
        label: 'السيرة الذاتية (اختياري)',
        hintText: 'اكتب لمحة عن سيرتك الذاتية',
        multiLine: true,
        validator: (_) => null,
        onChange: (v) => _dto.biography = v.isEmpty ? null : v,
      ),
      SizedBox(height: 3.h),
      InputField(
        formContext: context,
        initValue: poet?.address,
        suffixImage: AppAssets.homeIcon,
        label: 'مكان الإقامة (اختياري)',
        hintText: 'اكتب مكان الإقامة',
        validator: (_) => null,
        onChange: (v) => _dto.address = v.isEmpty ? null : v,
      ),
      SizedBox(height: 3.h),
      InputField(
        formContext: context,
        controller: _birthDate,
        suffixImage: AppAssets.dateIcon,
        label: 'تاريخ الميلاد (اختياري)',
        hintText: 'أدخل تاريخ ميلادك',
        validator: (_) => null,
        onTap: () async {
          final date = await AppDialogs.datePickerDialog(
              context: context,
              selectedDate: _dto.birthDate ?? poet?.birthDate ?? DateTime(2000),
              initDate: DateTime(2000));
          if (date == null) return;
          _dto.birthDate = date;
          _birthDate.text = convertSimpleFormat(date);
        },
      ),
    ];
  }
}
