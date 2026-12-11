import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_image.dart';

class BottomSheetCard extends StatelessWidget {
  final Widget icon;
  final String? title;
  final Widget subtitle;
  final bool withGradient;
  final VoidCallback? onTap;
  final bool isSelected;

  const BottomSheetCard({
    super.key,
    required this.icon,
    this.title,
    required this.subtitle,
    this.withGradient = false,
    this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? primaryColor : thirdGrayColor,width: 2),
          color: withGradient ? null : Colors.grey.shade100,
          gradient: withGradient
              ? const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [sevenColor, primaryColor],
                )
              : null,
          boxShadow: withGradient
              ? [
                  BoxShadow(
                    color: blackColor.withOpacity(0.5),
                    spreadRadius: 0,
                    blurRadius: 0,
                    offset: const Offset(0, 0),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            Visibility(
              visible: title != null,
              child: Padding(
                padding: EdgeInsets.only(top: 0.5.h),
                child: Texts.xSmall(
                  title ?? '',
                  color: withGradient ? whiteColor : Colors.black,
                ),
              ),
            ),
            SizedBox(height: 0.5.h),
            subtitle,
          ],
        ),
      ),
    );
  }
}
