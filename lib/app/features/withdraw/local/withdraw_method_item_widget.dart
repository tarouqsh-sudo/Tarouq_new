import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_model.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_image.dart';
import '../../../global/widgets/texts.dart';

class WithdrawMethodItemWidget extends StatelessWidget {
  final WithdrawalMethod withdrawalMethod;
  final int index;
  final int? selectedIndex;

  const WithdrawMethodItemWidget(
      {super.key,
      required this.withdrawalMethod,
      required this.index,
      required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: index != 0 ? 1.2.h : 0),
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: selectedIndex != null
            ? Border.all(
                color:
                    selectedIndex == index ? primaryColor : Colors.transparent,
                width: 3)
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Texts.medium(withdrawalMethod.methodName!),
          AppCachedImage(
              url: withdrawalMethod.logo, width: 9.w, height: 9.w),
        ],
      ),
    );
  }
}
