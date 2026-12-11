import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_circle_image.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/main.dart';
import '../../../../core/base_states/base_states.dart';
import '../../../../core/utils/easy_loading_config.dart';
import '../../../global/widgets/custom_drop_down.dart';
import '../cubits/group_cubit.dart';
import '../local/select_background_widget.dart';
import '../models/dto/create_group_dto.dart';
import '../models/group_type_model.dart';
import '../models/poet_count_system_model.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';

class CreateGroupScreen extends StatefulWidget {
  static const String routeName = '/CreateGroupScreen';
  final bool? isEditGroup;

  const CreateGroupScreen({super.key, this.isEditGroup});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  late UserModel user;
  CreateGroupDto createGroupDto = CreateGroupDto();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  TextEditingController nameCTRL = TextEditingController();
  GroupModel? group;
  @override
  void initState() {
    user = context.read<ProfileCubit>().getCachedUser()!;
    if (widget.isEditGroup == true) {
      group = context.read<GroupCubit>().state.group;
      if (group != null) {
        createGroupDto = CreateGroupDto(
          name: group!.name,
          groupTypes: GroupTypes.values.byName(group!.type),
          poetCountSystem: PoetCountSystem.values.byName(group!.poetCount),
        );
      }
      nameCTRL.text = group!.name;
    }
    super.initState();
  }

  void _handleSaveGroup() {
    if (!_formKey.currentState!.validate()) return;

    final groupId = widget.isEditGroup == true
        ? context.read<GroupCubit>().state.group?.id
        : null;
    final group = context.read<GroupCubit>().state.group;
    if (widget.isEditGroup == true &&
        group?.status == GroupStatus.started &&
        createGroupDto.poetCountSystem?.name != group?.poetCount) {
      AppSnackbars.showSnackBar(
          context, 'لا يمكن تغيير نظام الشعراء بعد بدء المحاورة', Colors.red);
      return;
    }

    if (widget.isEditGroup == true) {
      AppDialogs.generalDialog(
        context,
        title: 'تنبيه',
        contentText: 'هل أنت متأكد من تعديل المجموعة',
        firstButtonText: 'تعديل',
        secondButtonText: 'إلغاء',
        firstButtonFunc: () {
          context.pop();
          context
              .read<GroupCubit>()
              .saveGroup(createGroupDto, groupId: groupId);
        },
        secondButtonFunc: () => context.pop(),
      );
    } else {
      context.read<GroupCubit>().saveGroup(createGroupDto);
    }
  }

  void _handleDeleteGroup() {
    AppDialogs.generalDialog(
      context,
      title: 'تنبيه',
      contentText: 'هل أنت متأكد من حذف المجموعة؟',
      firstButtonText: 'حذف',
      secondButtonText: 'إلغاء',
      firstButtonFunc: () {
        context.pop();
        final groupId = context.read<GroupCubit>().state.group?.id;
        if (groupId != null) {
          context.read<GroupCubit>().deleteGroup(groupId);
        }
      },
      secondButtonFunc: () => context.pop(),
    );
  }

  @override
  @override
  Widget build(BuildContext context) {
    return BlocListener<GroupCubit, GroupState>(
      listenWhen: (previous, current) =>
          previous.groupDeleteStatus != current.groupDeleteStatus,
      listener: (context, state) {
        if (state.groupDeleteStatus == Status.loaded) {
          Loader.dismiss();
          AppSnackbars.showSnackBar(
              context, 'تم حذف المجموعة بنجاح', Colors.green);
          context.goUntil(HomeWrapper.routeName);
          return;
        }
      },
      child: BlocListener<GroupCubit, GroupState>(
        listenWhen: (previous, current) =>
            previous.saveGroupStatus != current.saveGroupStatus,
        listener: (context, s) {
          s.saveGroupStatus == Status.loading
              ? Loader.show()
              : Loader.dismiss();

          switch (s.saveGroupStatus) {
            case Status.loaded:
              if (widget.isEditGroup == true) {
                context.pop();
                context.read<GroupCubit>().fetchGroupDetail(s.group!.id);
                context
                    .read<GroupCubit>()
                    .socketRepo
                    .updateGroupTheme(s.group!.id, s.group!.theme!);
              } else {
                context.go(GroupScreen.routeName,
                    replacement: true, arguments: s.group!.id);
              }
            case Status.failed:
              // 39a: a picture the server refuses gets a clear message.
              final rejected = createGroupDto.image != null &&
                  (s.e?.imageRejected ?? false);
              AppDialogs.failedDialog(context,
                  networkError: rejected ? null : s.e,
                  contentText: rejected
                      ? CustomDioException.imageRejectedMessage
                      : 'حدث خطأ، حاول مرة أخرى');
              break;
            default:
          }
        },
        child: CustomScaffold(
          withAppbar: true,
          centerTitleAppBar: true,
          withNavBar: true,
          actionsAppBar: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: Image.asset(
                AppAssets.appLogo,
                width: 65,
                height: 65,
              ),
            ),
          ],
          titleAppbar:
              widget.isEditGroup! ? 'تعديل المجموعة' : 'إنشاء مجموعة جديدة',
          body: ListView(
            padding: EdgeInsets.only(
              bottom: 9.h,
            ),
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 5.w),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (!widget.isEditGroup!)
                        Text(
                          'قم بإنشاء مجموعتك واضف عليها الشعراء للقيام بمحاورة شعرية.',
                          style: Ts.bodyMedium.copyWith(
                            color: blackColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      SizedBox(
                        height: 1.h,
                      ),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.asset(
                            AppAssets.frameImageGroup,
                            width: 55.w,
                            height: 55.w,
                          ),
                          CustomCircleImage(
                            networkImage: widget.isEditGroup == true
                                ? context
                                        .read<GroupCubit>()
                                        .state
                                        .group
                                        ?.image ??
                                    ''
                                : '',
                            size: 100,
                            onSelectImage: (image) {
                              createGroupDto.image = image;
                            },
                            // 39a: an existing duel can drop its picture.
                            onRemoveImage: widget.isEditGroup == true
                                ? () => createGroupDto.removeImage = true
                                : null,
                          ),
                        ],
                      ),
                      SizedBox(height: 2.h),
                      InputField(
                        label: 'اسم المجموعة',
                        hintText: 'اضف اسم مميز للمجموعة',
                        valMessage: 'حقل اسم المجموعة يجب أن لايكون فارغاً',
                        suffixImage: AppAssets.groupNameIcon,
                        controller: nameCTRL,
                        onChange: (String value) {
                          if (value.isNotEmpty) {
                            createGroupDto.name = value;
                          } else {
                            createGroupDto.name = null;
                          }
                        },
                      ),
                      SizedBox(
                        height: 2.h,
                      ),
                      CustomDropDown<GroupTypeModel>(
                        label: 'نوع المجموعة',
                        list: AppConstants.groupTypesList,
                        hint: 'اختر نوع المجموعة',
                        selectedItems: [
                          if (createGroupDto.groupTypes != null)
                            AppConstants.groupTypesList.firstWhere(
                              (element) =>
                                  element.groupTypes ==
                                  createGroupDto.groupTypes,
                            )
                          else
                            AppConstants.groupTypesList[0]
                        ],
                        onSelectItem: (List<GroupTypeModel> groupTypesList) {
                          if (groupTypesList.isNotEmpty) {
                            createGroupDto.groupTypes =
                                groupTypesList[0].groupTypes;
                          } else {
                            createGroupDto.groupTypes = null;
                          }
                        },
                        isMultiSelect: false,
                      ),
                      SizedBox(
                        height: 2.h,
                      ),
                      CustomDropDown<PoetCountSystemModel>(
                        label: 'نظام الشعراء',
                        list: AppConstants.poetCountSystemList,
                        hint: 'اختر عدد الشعراء',
                        selectedItems: [
                          if (createGroupDto.poetCountSystem != null)
                            AppConstants.poetCountSystemList.firstWhere(
                                (element) =>
                                    element.poetCountSystem ==
                                    createGroupDto.poetCountSystem)
                          else
                            AppConstants.poetCountSystemList[0]
                        ],
                        isMultiSelect: false,
                        onSelectItem:
                            (List<PoetCountSystemModel> poetCountSystemList) {
                          if (poetCountSystemList.isNotEmpty) {
                            createGroupDto.poetCountSystem =
                                poetCountSystemList[0].poetCountSystem;
                          } else {
                            createGroupDto.poetCountSystem = null;
                          }
                        },
                      ),
                      if (widget.isEditGroup != true &&
                          context
                                  .read<ProfileCubit>()
                                  .getCachedUser()
                                  ?.accountRole ==
                              'poet')
                        Padding(
                          padding: EdgeInsets.only(top: 1.h),
                          child: SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            activeColor: primaryColor,
                            value: createGroupDto.ownerPerforms ?? true,
                            onChanged: (v) => setState(
                                () => createGroupDto.ownerPerforms = v),
                            title: Text('سأشارك كشاعر في هذه المحاورة',
                                style: Ts.bodySmall
                                    .copyWith(color: blackColor)),
                            subtitle: Text(
                                'إذا أوقفته تدير المحاورة دون أن تأخذ مقعد شاعر',
                                style: Ts.bodySmall.copyWith(
                                    color: Colors.grey.shade600,
                                    fontSize: 12)),
                          ),
                        ),
                      if (widget.isEditGroup == true && group!.theme!.isPaid)
                        SelectThemeWidget(
                          onSelectTheme: (List<int> imagesListIds) {
                            createGroupDto.backgroundId =
                                group!.theme!.backgrounds?[imagesListIds[0]].id;
                            createGroupDto.themeId = group!.theme!.id;
                          },
                          isMultiSelect: false,
                          images: group!.theme!.backgrounds ?? [],
                        ),
                      SizedBox(height: 2.h),
                      Button(
                        text: widget.isEditGroup!
                            ? 'تعديل المجموعة'
                            : 'إنشاء مجموعة',
                        onPressed: _handleSaveGroup,
                      ),
                      SizedBox(height: 2.h),
                      // Owner only, never for a pool duel.
                      if (widget.isEditGroup == true &&
                          context.read<GroupCubit>().canDeleteGroup)
                        Button(
                          text: "حذف المجموعة",
                          onPressed: _handleDeleteGroup,
                          buttonColor: Colors.red,
                        )
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
