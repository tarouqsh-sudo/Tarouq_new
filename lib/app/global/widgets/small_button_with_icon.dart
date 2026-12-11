import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';

class SmallButtonWithIcon extends StatelessWidget {
  final String title;
  final Widget? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final bool withBorder;
  final void Function()? onPressed;

  const SmallButtonWithIcon({
    super.key,
    required this.title,
    required this.onPressed,
    this.icon,
    this.backgroundColor = primaryColor,
    this.foregroundColor = Colors.white,
    this.borderColor = primaryColor,
    this.withBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 25.w,
      child: Card(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5),
            side: BorderSide(color: borderColor, width: 0.5)),
        elevation: 0,
        color: backgroundColor,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.symmetric(
                vertical: context.isSmallScreen ? 0.7.h : 0.9.h,
                horizontal: 1.w),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Texts.xSmall(title,
                      style: Ts.bodySmall
                          .copyWith(fontSize: 15.sp, color: foregroundColor)),
                  Visibility(
                    visible: icon != null,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 1.w),
                      child: icon,
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
