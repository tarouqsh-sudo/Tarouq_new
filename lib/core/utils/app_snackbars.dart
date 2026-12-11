import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/styles/style.dart';

import '../../main.dart';

class AppSnackbars {
  static SnackBar customSnackBar(message, color) => SnackBar(
        width: 65.w,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        backgroundColor: color,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(5.w))),
        content: Center(
            child: Text(
          message,
          style: Ts.bodySmall.copyWith(color: Colors.white, fontSize: 14.sp),
          maxLines: 4,
          textAlign: TextAlign.center,
        )),
      );

  static void showSnackBar(BuildContext context, String message, Color color,
      {bool clearPreviousSnacks = true}) {
    if (clearPreviousSnacks) ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(MyApp.navigatorKey.currentState!.context).showSnackBar(
      customSnackBar(message, color),
    );
  }
}
