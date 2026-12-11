import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/styles/style.dart';

class OrAuthWidget extends StatelessWidget {
  final bool isLogin;

  const OrAuthWidget({super.key, required this.isLogin});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: sixColor,
            ),
          ),
        ),
        // Padding(
        //   padding: EdgeInsets.symmetric(horizontal: 3.w),
        //   child: Text(
        //     isLogin ? 'سجل دخول عن طريق' : 'انشاء حساب عن طريق',
        //     style: Theme.of(context)
        //         .textTheme
        //         .bodySmall!
        //         .copyWith(color: Theme.of(context).primaryColor),
        //   ),
        // ),
        Expanded(
          child: Container(
            height: 1,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: sixColor,
            ),
          ),
        ),
      ],
    );
  }
}
