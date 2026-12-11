import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

class DividerWithCenteredText extends StatelessWidget {
  final String text;
  const DividerWithCenteredText({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.max,
      children: [
        Expanded(
          child: Divider(
            indent: 2.w,
            endIndent: 2.w,
            color: secondaryGrayColor,
          ),
        ),
        Texts.medium(text, color: primaryColor),
        Expanded(
          child: Divider(
            indent: 2.w,
            endIndent: 2.w,
            color: secondaryGrayColor,
          ),
        ),
      ],
    );
  }
}
