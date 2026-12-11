import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:just_audio/just_audio.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/local/gift_item_widget.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/themes/cubits/theme_cubit.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';

import '../../group/local/select_background_widget.dart';

class ThemeDetailScreen extends StatefulWidget {
  static const routeName = '/ThemeDetailScreen';

  const ThemeDetailScreen({super.key});

  @override
  State<ThemeDetailScreen> createState() => _ThemeDetailScreenState();
}

class _ThemeDetailScreenState extends State<ThemeDetailScreen> {
  late bool isPremiumTheme;
  final AudioPlayer _audioPlayer = AudioPlayer();
  late GroupModel group;

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    context.read<ThemeCubit>().fetchThemeDetails();
    group = context.read<GroupCubit>().state.group!;
    isPremiumTheme = group.theme!.isPaid;
  }

  Future<void> _playFlashVoice(String? voiceUrl) async {
    if (voiceUrl == null || voiceUrl.isEmpty) return;

    try {
      await _audioPlayer.stop();
      await _audioPlayer.setUrl(voiceUrl);
      await _audioPlayer.play();
    } catch (e) {
      debugPrint('Error playing flash voice: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      actionsAppBar: [
        Padding(
            padding: EdgeInsetsDirectional.only(end: 4.w),
            child: Image.asset(
              AppAssets.appLogo,
              width: 65,
              height: 65,
            )),
      ],
      centerTitleAppBar: true,
      titleAppbar: 'تفاصيل الثيم',
      withAppbar: true,
      withGradientBackground: false,
      withNavBar: true,
      body: BlocConsumer<ThemeCubit, ThemeState>(
        listener: (context, state) {
          state.buyStatus == Status.loading ? Loader.show() : Loader.dismiss();
          if (state.buyStatus == Status.failed) {
            AppDialogs.failedDialog(context, networkError: state.e);
          }
          if (state.buyStatus == Status.loaded) {
            context.read<GroupCubit>().updateGroupTheme(state.themeDetail!);
            context
                .read<GroupCubit>()
                .socketRepo
                .updateGroupTheme(group.id, state.themeDetail!);
            context.pop(value: true);
            AppSnackbars.showSnackBar(
                context, "تهانينا تم شراء الثيم المميز بنجاح", primaryColor);
          }
        },
        builder: (context, state) {
          if (state.status == Status.loading) {
            return const Center(child: LoadingWidget());
          }
          if (state.status == Status.failed) {
            return Center(
              child: TryAgain(
                error: state.e,
                onPressed: () => context.read<ThemeCubit>().fetchThemeDetails(),
              ),
            );
          }
          final theme = state.themeDetail!;
          return SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(4.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(color: sevenColor),
                  Row(
                    children: [
                      Texts.headlineLarge(theme.name),
                      const Spacer(),
                      Texts.medium('${theme.cost}', color: primaryColor),
                      SizedBox(width: 2.w),
                      SvgPicture.asset(AppAssets.diamondIcon, width: 24),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  SelectThemeWidget(
                      images: theme.backgrounds ?? [],
                      onSelectTheme: (index) {
                        //context.read<ThemeCubit>().selectBackground(index);
                      },
                      selectedIndex: 0),
                  SizedBox(height: 1.h),
                  Divider(color: sevenColor),
                  SizedBox(height: 1.h),
                  Texts.headlineLarge('قسم الرسائل الفورية'),
                  SizedBox(height: 2.h),
                  GridView.count(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 3,
                      mainAxisSpacing: 2.h,
                      crossAxisSpacing: 3.w,
                      childAspectRatio: 2.5,
                      children: theme.flashs
                          .map((flash) => _buildMessageButton(flash))
                          .toList()),
                  Padding(
                      padding: EdgeInsets.symmetric(vertical: 1.h),
                      child: Texts.small(
                        'بالإضافة إلى جميع الرسائل الفورية في الثيم المجاني',
                        style: TextStyle(color: primaryColor, fontSize: 12.px),
                      )),
                  SizedBox(height: 1.h),
                  const Divider(color: sevenColor),
                  SizedBox(height: 1.h),
                  Texts.headlineLarge('قسم الهدايا'),
                  SizedBox(height: 2.h),
                  GridView.count(
                    padding: const EdgeInsets.all(2),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 4,
                    mainAxisSpacing: 2.h,
                    crossAxisSpacing: 3.w,
                    children: List.generate(
                      theme.gifts.length,
                      (index) => BottomSheetCard(
                          title: theme.gifts[index].name,
                          icon: Image.network(theme.gifts[index].icon),
                          subtitle: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Texts.xSmall(
                                  theme.gifts[index].diamond.toString(),
                                  color: primaryColor),
                              const Icon(Icons.diamond_outlined,
                                  color: primaryColor, size: 15),
                            ],
                          ),
                          withGradient: true),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 1.h),
                    child: Texts.small(
                      'بالإضافة إلى جميع الهدايا في الثيم المجاني',
                      style: TextStyle(color: primaryColor, fontSize: 12.px),
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Center(
                    child: Button(
                      onPressed: () => isPremiumTheme
                          ? {}
                          : group.status == GroupStatus.started
                              ? AppSnackbars.showSnackBar(
                                  context,
                                  'الرجاء إيقاف المحاورة قبل تغيير الثيم',
                                  Colors.red)
                              : context
                                  .read<ThemeCubit>()
                                  .switchToPaidTheme(theme.id, group.id),
                      text:
                          isPremiumTheme ? 'تم شراء الثيم بنجاح' : 'شراء الثيم',
                      icon: CupertinoIcons.cart,
                      buttonColor: primaryColor,
                      textColor: Colors.white,
                      buttonWidth: 80.w,
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Widget _buildMessageButton(String text) {
  //   return Container(
  //       padding: EdgeInsets.zero,
  //       decoration: BoxDecoration(
  //         border: Border.all(color: Colors.grey.shade300),
  //         borderRadius: BorderRadius.circular(8),
  //       ),
  //       alignment: Alignment.center,
  //       child: Texts.small(text));
  // }
  Widget _buildMessageButton(Flash flash) {
    return GestureDetector(
      onTap: () => _playFlashVoice(flash.filePath),
      child: Container(
        padding: EdgeInsets.zero,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Texts.small(flash.name),
      ),
    );
  }
}
