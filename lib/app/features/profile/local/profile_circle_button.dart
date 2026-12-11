import 'package:flutter/material.dart';

import '../../../../core/styles/style.dart';
import '../../../global/widgets/texts.dart';

class ProfileCircleButton extends StatelessWidget {

  final String title;
  final Widget icon;
  final void Function() onTap;
  const ProfileCircleButton(
      {super.key, required this.title, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: primaryColor,
            child: icon,
          ),
          Texts.small(title),
        ],
      ),
    );
  }
}