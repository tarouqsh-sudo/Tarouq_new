import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';

import '../../../core/styles/style.dart';
import 'button.dart';

class OurDialog extends StatelessWidget {
  final Widget? icon;
  final String title;
  final String description;
  final String firstButtonText;
  final Function? firstButtonFunc;
  final String? secondButtonText;
  final Function? secoundButtonFunc;
  final bool preventBackword;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  const OurDialog(
      {super.key,
      this.icon,
      required this.description,
      this.secondButtonText,
      this.secoundButtonFunc,
      this.firstButtonFunc,
      this.preventBackword = false,
      required this.firstButtonText,
      this.color,
      required this.title,
      this.padding});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !preventBackword,
      child: SimpleDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          insetPadding: EdgeInsets.symmetric(horizontal: 2.w),
          contentPadding:
              padding ?? EdgeInsets.symmetric(horizontal: 1.w, vertical: 2.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon!,
                SizedBox(height: 2.h),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black, fontSize: 17.sp),
                ),
                SizedBox(height: title == '' ? 0.h : 0.5.h),
                SizedBox(
                  width: 60.w,
                  child: Text(description,
                      textAlign: TextAlign.center, style: Ts.bodySmall.copyWith(color: secondaryColor)),
                ),
                SizedBox(height: 3.h),
                secondButtonText == "" || secondButtonText == null
                    ? Button(
                        text: firstButtonText,
                        textColor: color == Colors.white
                            ? secondaryColor
                            : Colors.white,
                        elevation: 0,
                        buttonWidth: 60.w,
                        // borderColor: secondColor,
                        buttonHight: 5.h,
                        onPressed: () {
                          firstButtonFunc == null
                              ? context.pop()
                              : firstButtonFunc!();
                        },
                        buttonColor: color ?? primaryColor,
                        raduis: 10.Q,
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          if (firstButtonText != "HideForIos")
                            Button(
                              text: firstButtonText,
                              textColor: whiteColor,
                              elevation: 0,
                              buttonWidth: 60.w,
                              buttonHight: 5.h,
                              // borderColor: secondColor,
                              onPressed: () {
                                firstButtonFunc == null
                                    ? context.pop()
                                    : firstButtonFunc!();
                              },
                              buttonColor: primaryColor,
                            ),
                          SizedBox(height: 2.h),
                          Button(
                            text: secondButtonText!,
                            textColor: blackColor,
                            elevation: 0,
                            buttonWidth: 60.w,
                            buttonHight: 5.h,
                            onPressed: () {
                              secoundButtonFunc == null
                                  ? context.pop()
                                  : secoundButtonFunc!();
                            },
                            buttonColor: sevenColor,
                          )
                        ],
                      ),
              ],
            ),
          ]),
    );
  }
}
