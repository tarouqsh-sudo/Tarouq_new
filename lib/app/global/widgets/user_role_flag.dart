import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg_provider/flutter_svg_provider.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

class UserRoleFlag extends StatelessWidget {
  final String text;
  const UserRoleFlag({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
        width: 15.w,
        height: 10.h,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
            image: DecorationImage(image: Svg('assets/images/svg/Frame.svg'))),
        child: Transform.rotate(
            angle: -pi / 4,
            child: Container(
              padding: EdgeInsets.only(bottom: 3.h),
              width: 27.w,
              child: Text(
                text,
                softWrap: false,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 15.sp,
                    color: Colors.white,
                    fontWeight: FontWeight.bold),
              ),
            )));
  }
}
