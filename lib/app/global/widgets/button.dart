import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/utils/app_constants.dart';

import '../../../core/styles/style.dart';

class Button extends StatelessWidget {
  final String text;
  final Function()? onPressed;
  final double? buttonWidth;
  final double? buttonHight;
  final Color buttonColor;
  final Color textColor;
  final double? elevation;
  final Color? borderColor;
  final double boarderWidth;
  final Color? iconColor;
  final IconData? icon;
  final double? fontSize;
  final bool enable;
  final double? raduis;
  final Image? imageIcon;
  final String? textFontFamily;
  const Button(
      {super.key,
      required this.text,
      required this.onPressed,
      this.buttonWidth,
      this.buttonHight,
      this.buttonColor = primaryColor,
      this.textColor = whiteColor,
      this.elevation,
      this.borderColor,
      this.icon,
      this.enable = true,
      this.iconColor,
      this.raduis,
      this.fontSize,
      this.imageIcon,
      this.boarderWidth = 2,
      this.textFontFamily = AppConstants.appfontFamily1});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
        width: buttonWidth ?? 80.w,
        height: buttonHight ?? 7.5.h,
        child: icon == null && imageIcon == null
            ? ElevatedButton(
                style: TextButton.styleFrom(
                    elevation: elevation,
                    backgroundColor: buttonColor,
                    disabledBackgroundColor: primaryGrayColor,
                    shape: RoundedRectangleBorder(
                        side: borderColor == null
                            ? BorderSide.none
                            : BorderSide(
                                color: borderColor!, width: boarderWidth),
                        borderRadius: BorderRadius.circular(raduis ?? 12))),
                onPressed: enable ? onPressed : null,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.normal,
                      fontSize: fontSize ?? 18.sp,
                      fontFamily: textFontFamily,
                      letterSpacing: 0,
                    ),
                  ),
                  // Texts.small(text, color: textColor),
                ))
            : ElevatedButton.icon(
                style: TextButton.styleFrom(
                  elevation: elevation,
                  backgroundColor: buttonColor,
                  shape: RoundedRectangleBorder(
                      side: borderColor == null
                          ? BorderSide.none
                          : BorderSide(color: borderColor!, width: 2),
                      borderRadius: BorderRadius.circular(raduis ?? 20)),
                ),
                onPressed: enable ? onPressed : null,
                iconAlignment: IconAlignment.end,
                icon: imageIcon != null
                    ? imageIcon!
                    : Icon(
                        icon,
                        color: iconColor ?? Colors.white,
                      ),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: imageIcon != null
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: fontSize ?? 18.sp,
                      fontFamily: textFontFamily,
                      letterSpacing: 0,
                    ),
                  ),
                )));
  }
}
