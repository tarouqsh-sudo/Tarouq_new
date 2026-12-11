import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import '../../../core/styles/style.dart';
import '../../../core/utils/app_assets.dart';
import 'texts.dart';

class RowBalanceWidget extends StatelessWidget {
  final String title;

  final bool? isMoney;

  final String amount;

  final bool isPriceOfDiamond;

  const RowBalanceWidget(
      {super.key,
      required this.title,
      this.isMoney,
      required this.amount,
      this.isPriceOfDiamond = false});

  @override
  Widget build(BuildContext context) {
    if (isMoney != null && isPriceOfDiamond == true) {
      assert(false, 'Must ==> isMoney = null When isPriceOfDiamond = true');
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        !isPriceOfDiamond
            ? Texts.headlineLarge(title)
            : Texts.headlineMedium(title),
        !isPriceOfDiamond
            ? Row(
                children: [
                  Texts.headlineLarge(amount, color: primaryColor),
                  SizedBox(
                    width: 1.w,
                  ),
                  !isMoney!
                      ? SvgPicture.asset(AppAssets.diamondIcon)
                      : Texts.headlineLarge('ريال', color: primaryColor),
                ],
              )
            : Row(
                children: [
                  SvgPicture.asset(AppAssets.diamondIcon),
                  SizedBox(
                    width: .5.w,
                  ),
                  Texts.headlineMedium('=', color: primaryColor),
                  SizedBox(
                    width: .5.w,
                  ),
                  Texts.headlineMedium(amount, color: primaryColor),
                  SizedBox(
                    width: .5.w,
                  ),
                  Texts.headlineMedium('ريال', color: primaryColor),
                ],
              ),
      ],
    );
  }
}
