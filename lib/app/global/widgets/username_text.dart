import 'package:flutter/material.dart';
import 'package:tarouq/core/styles/style.dart';

/// `@username` in grey, always left to right.
class UsernameText extends StatelessWidget {
  final String username;
  final double fontSize;

  const UsernameText(this.username, {super.key, this.fontSize = 13});

  @override
  Widget build(BuildContext context) {
    return Text(
      '@$username',
      textDirection: TextDirection.ltr,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Ts.bodySmall.copyWith(
          color: Colors.grey.shade700, fontSize: fontSize, letterSpacing: 0),
    );
  }
}
