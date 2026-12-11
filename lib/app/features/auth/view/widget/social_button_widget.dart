import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import '../../../../../core/styles/style.dart';

class SocialButtonWidget extends StatelessWidget {
  final String iconImage;
  final void Function() onTap;

  const SocialButtonWidget(
      {super.key, required this.iconImage, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 26.w,
        height: 14.w,
        decoration: BoxDecoration(
          color: whiteColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: SvgPicture.asset(
            iconImage,
            width: 26,
            height: 26,
          ),
        ),
      ),
    );
  }
}
