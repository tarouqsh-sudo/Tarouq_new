import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/utils/app_assets.dart';

class TryAgain extends StatelessWidget {
  final CustomDioException? error;
  final dynamic Function()? onPressed;
  const TryAgain({super.key, required this.error, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      SvgPicture.asset(AppAssets.error),
      SizedBox(height: 2.h),
      Texts.headlineMedium(error?.toString() ?? 'حدث خطأ ما'),
      SizedBox(height: 2.h),
      Button(
          text: 'إعادة المحاولة',
          onPressed: onPressed,
          buttonWidth: 70.w,
          buttonHight: 5.h),
    ]));
  }
}
