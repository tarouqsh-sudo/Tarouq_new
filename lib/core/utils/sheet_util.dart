import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';

Future<List<dynamic>> showSheet(BuildContext context, Widget child,
    {bool isScrollControlled = false}) async {
  await showModalBottomSheet(
    context: context,
    elevation: 3,
    isScrollControlled: isScrollControlled,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20.Q), topRight: Radius.circular(20.Q))),
    builder: (context) => ClipRRect(
      borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.Q), topRight: Radius.circular(20.Q)),
      child: child,
    ),
  );
  return [];
}
