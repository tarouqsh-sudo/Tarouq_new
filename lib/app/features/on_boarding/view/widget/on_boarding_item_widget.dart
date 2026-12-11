import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/on_boarding/model/on_boarding_item_model.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

class OnBoardingItemWidget extends StatelessWidget {
  final OnBoardingItemModel onBoardingItemModel;

  const OnBoardingItemWidget({super.key, required this.onBoardingItemModel});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          onBoardingItemModel.backgroundImage,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
        Opacity(
          opacity: .2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              PositionedDirectional(
                start: -58.w,
                end: 4.w,
                child: Image.asset(
                  AppAssets.arabicDecorationUpImage,
                  height: 50.3.h,
                ),
              ),
              PositionedDirectional(
                bottom: 0,
                start: -58.w,
                end: 4.w,
                child: Image.asset(
                  AppAssets.arabicDecorationDownImage,
                  height: 50.3.h,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                primaryColor.withOpacity(.5),
                thirdColor.withOpacity(.5),
                whiteColor.withOpacity(.5)
              ],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(start: 5.w, end: 2.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                onBoardingItemModel.title,
                style:
                    Ts.bodySmall.copyWith(fontSize: 60.px, color: primaryColor),
              ),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      onBoardingItemModel.desc,
                      style: Ts.bodySmall.copyWith(fontSize: 24.px),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
