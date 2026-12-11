import 'package:flutter/material.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

class SmallButton extends StatelessWidget {
  final String title;
  final bool primaryStyle;
  final String? titleFontFamily;
  final bool withBorder;
  final void Function()? onPressed;

  const SmallButton(
      {super.key,
      required this.title,
      this.primaryStyle = true,
      required this.onPressed,
      this.withBorder = false,
      this.titleFontFamily});

  @override
  Widget build(BuildContext context) {
    return withBorder
        ? ElevatedButton(
            onPressed: onPressed,
            child: Texts.xSmall(title, color: primaryColor),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  side: const BorderSide(color: primaryColor),
                  borderRadius: BorderRadius.circular(20)),
              // backgroundColor: primaryStyle ? primaryColor : Colors.white,
              minimumSize: const Size(20, 20),
            ),
          )
        : ElevatedButton(
            onPressed: onPressed,
            child: Texts.xSmall(title,
                color: primaryStyle ? Colors.white : blackColor,
                fontFamily: titleFontFamily),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryStyle ? primaryColor : Colors.white,
              minimumSize: const Size(20, 20),
            ),
          );
  }
}
