import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

class EarningsCards extends StatelessWidget {
  const EarningsCards({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [secondaryColor, primaryColor])),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
            child: Column(
              children: [
                ListTile(
                    contentPadding: const EdgeInsets.all(5),
                    title: Row(
                      children: [
                        Texts.headlineMedium('كامل الارباح', color: whiteColor),
                        const Spacer(),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Texts.medium("6078", color: whiteColor),
                            SizedBox(width: 1.w),
                            const Icon(Icons.diamond_outlined,
                                color: whiteColor, size: 15),
                          ],
                        ),
                      ],
                    ),
                    subtitle: Texts.small(
                        'يمكنك استلام أرباحك من الهدايا عن طريق ادخال القيمة المالية والتوجه الى نوع البنك الذي تريد سحب المبلغ منه',
                        color: whiteColor)),
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: InputField(
                          hintText: "ادخل قيمة المبلغ",
                          controller: TextEditingController()),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      flex: 3,
                      child: Container(
                          padding: EdgeInsets.all(15.Q),
                          decoration: BoxDecoration(
                              color: secondaryColor,
                              borderRadius: BorderRadius.circular(10)),
                          child: Center(
                              child: Texts.headlineSmall("سحب الارباح",
                                  color: whiteColor))),
                    )
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
            top: -40, left: -16, child: SvgPicture.asset(AppAssets.star)),
      ],
    );
  }
}
