import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

class ContactUsCardWidget extends StatelessWidget {
  final String icon;

  final String title;

  final void Function() onTap;
  final double? widthIcon;
  final double? heightIcon;
  const ContactUsCardWidget(
      {super.key,
      required this.icon,
      required this.title,
      required this.onTap,  this.widthIcon,  this.heightIcon});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 25.w,
        width: 25.w,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: primaryColor, width: 3),
            color: Theme.of(context).cardColor),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              icon,
              width: widthIcon?? 25,
              height: heightIcon??25,
              color: primaryColor,
            ),
            SizedBox(
              height: 1.2.h,
            ),
            Texts.headlineMedium(
              title,
              color: primaryColor,
              textAlign: TextAlign.center,
              maxLines: 2,
            )
          ],
        ),
      ),
    );
  }
}
