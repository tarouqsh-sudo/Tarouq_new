import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class GradientCircleButton extends StatelessWidget {
  final String? iconPath;
  final Function()? onTap;
  final Color primaryAvatarColor;

  const GradientCircleButton(
      {super.key,
      required this.primaryAvatarColor,
      required this.iconPath,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 15.w,
        child: Container(
            padding: const EdgeInsets.all(2),
            width: double.infinity,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  primaryAvatarColor.withOpacity(1),
                  Colors.white.withOpacity(1),
                ],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(3.Q),
              child: SvgPicture.asset(iconPath!, height: 2.h),
            )),
      ),
    );
  }
}
