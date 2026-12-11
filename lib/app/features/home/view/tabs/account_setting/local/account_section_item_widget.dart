import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/styles/style.dart';
import '../../../../../../global/widgets/texts.dart';
import '../model/account_section_item_model.dart';

class AccountSectionItemWidget extends StatelessWidget {
  final AccountSectionItemModel accountSectionItemModel;

  const AccountSectionItemWidget(
      {super.key, required this.accountSectionItemModel});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: accountSectionItemModel.onTap,
          child: Padding(
            padding: EdgeInsets.all(2.3.w),
            child: Row(
              children: [
                SvgPicture.asset(
                  accountSectionItemModel.iconImage!,
                  width: 18,
                  height: 18,
                  color:
                      accountSectionItemModel.colorTitleAndIcon ?? blackColor,
                ),
                SizedBox(
                  width: 4.w,
                ),
                Texts.headlineSmall(
                  accountSectionItemModel.title!,
                  color: accountSectionItemModel.colorTitleAndIcon,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
