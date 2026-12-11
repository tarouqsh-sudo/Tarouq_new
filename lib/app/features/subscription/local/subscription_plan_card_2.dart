import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

class SubscriptionPlanCard2 extends StatelessWidget {
  const SubscriptionPlanCard2({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.all(8.0),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
                width: 80.w,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(width: 1, color: secondaryGrayColor)),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title:
                            Texts.headlineSmall('إعجابات و تشجيعات غير محدودة'),
                        leading: const Icon(Icons.check, color: blackColor),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Texts.headlineSmall('جوائز غير محدودة'),
                        leading: const Icon(Icons.check, color: blackColor),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Texts.headlineSmall('تقييم الحكام'),
                        leading: const Icon(Icons.check, color: blackColor),
                      ),
                      Texts.small(
                          "قم بالتواصل والدردشة مع أشخاص من أي مكان في\n العالم.",
                          color: primaryColor),
                    ],
                  ),
                )),
            Positioned(
              top: -10,
              left: 20.w,
              right: 20.w,
              child: Container(
                  width: 10.w,
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(width: 1, color: secondaryGrayColor)),
                  child: Center(
                    child: Texts.small('متضمن مع طاروق'),
                  )),
            ),
          ],
        ));
  }
}
