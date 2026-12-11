
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

import '../../../../core/styles/style.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../global/widgets/input_field.dart';

class InputAmountSection extends StatelessWidget {
  final TextEditingController ctrl;
  final String? Function(String?)? validator;

  const InputAmountSection({
    Key? key,
    required this.ctrl,
    this.validator,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InputField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            suffixImage: AppAssets.diamondIcon,
            hintTextStyle: Ts.bodyMedium.copyWith(
              color: blackColor,
            ),
            inputTextStyle: Theme.of(context)
                .textTheme
                .bodyMedium!
                .copyWith(color: blackColor),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp("[0-9]"))
            ],
            hintText: 'ادخل المبلغ',
            validator: validator),
        SizedBox(height: 1.5.h),
        const Divider(color: sevenColor),
      ],
    );
  }
}
