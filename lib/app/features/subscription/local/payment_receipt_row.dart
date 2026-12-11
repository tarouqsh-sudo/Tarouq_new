
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';

class PaymentReceiptRow extends StatelessWidget {
  final String title;
  final String value;
  final bool isTotal;

  const PaymentReceiptRow(
      {super.key,
      required this.title,
      required this.value,
      this.isTotal = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 1.h,horizontal: 1.w),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Texts.headlineSmall(title,
              fontWeight: isTotal ? FontWeight.bold : null),
          const Spacer(),
         isTotal?Texts.headlineLarge(value): Texts.headlineMedium(value),
        ],
      ),
    );
  }
}