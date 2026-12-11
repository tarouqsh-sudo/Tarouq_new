import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/post/view/create_post_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/custom_circle_image.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

class ReelInput extends StatelessWidget {
  final String image;
  const ReelInput({super.key, required this.image});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
      child: Row(
        children: [
          CustomCircleImage(
            networkImage: image,
            size: 35,
            withBorder: false,
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 2.w),
              child: CupertinoTextField(
                onTap: () async {
                  var postCreated =
                      await context.go(CreatePostScreen.routeName);
                  if (postCreated == true) {
                    context.read<ProfileCubit>().fetchMyBlogs(refresh: true);
                  }
                },
                readOnly: true,
                suffix: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2.w),
                  child: SvgPicture.asset(AppAssets.attachment),
                ),
                suffixMode: OverlayVisibilityMode.always,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white.withOpacity(0.7),
                ),
                placeholder: 'بماذا تفكر ؟',
                placeholderStyle:
                    Ts.bodySmall.copyWith(color: secondaryGrayColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
