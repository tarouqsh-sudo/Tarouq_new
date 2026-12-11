import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import '../../../../../../../core/styles/style.dart';
import '../../../../../../global/widgets/texts.dart';
import '../model/account_section_item_model.dart';
import 'account_section_item_widget.dart';

class AccountSectionWidget extends StatelessWidget {
  final String titleSection;

  final List<AccountSectionItemModel> accountSectionItemsList;

  const AccountSectionWidget(
      {super.key,
      required this.accountSectionItemsList,
      required this.titleSection});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Texts.headlineLarge(
          titleSection,
        ),
        SizedBox(
          height: 2.h,
        ),
        Container(
          padding: EdgeInsets.all(1.w),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: whiteColor.withOpacity(.5),
              boxShadow: const [
                BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, 0.03),
                    blurRadius: 6,
                    spreadRadius: 0,
                    offset: Offset(0, 2))
              ]),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: accountSectionItemsList.map(
                (item) {
                  return AccountSectionItemWidget(
                    accountSectionItemModel: item,
                  );
                },
              ).toList()),
        ),
      ],
    );
  }
}
