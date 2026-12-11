import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/packages/view/local/package_bottom_sheet.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/sheet_util.dart';

class RechargeButton extends StatelessWidget {
  final int userDiamonds;
  const RechargeButton({super.key, required this.userDiamonds});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 0.h),
      child: TextButton(
        style: TextButton.styleFrom(
          elevation: 0,
          backgroundColor: whiteColor,
          minimumSize: const Size(120, 20),
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: primaryColor, width: 0.5),
            borderRadius: BorderRadius.all(Radius.circular(5)),
          ),
        ),
        onPressed: ()  {
          showSheet(
            context,
            PackagesBottomSheet(userDiamonds: userDiamonds),
            isScrollControlled: true,
          );
        },
        child: Texts.xSmall('اعادة شحن الجواهر'),
      ),
    );
  }
}
