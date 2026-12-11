import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

import '../../../../global/widgets/texts.dart';

class SectionTitle extends StatelessWidget {
  final String title;

  final Function()? onPressed;

  const SectionTitle({super.key, this.onPressed, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Padding(
          padding:  EdgeInsets.symmetric(horizontal: 4.w,vertical: 1.h),
          child: Texts.headlineMedium(title, color: primaryColor),
        ),
        const Spacer(),
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextButton.icon(
            onPressed: onPressed,
            label: Texts.xSmall("عرض المزيد"),
            icon: SvgPicture.asset(AppAssets.seeAllIcon),
          ),
        )
      ],
    );
  }
}
