import 'package:flutter/material.dart';

import '../../../core/styles/style.dart';

class LoadingWidget extends StatelessWidget {
  final double? size;
  final double? padding;
  const LoadingWidget({super.key, this.size, this.padding});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.0, top: padding ?? 0.0),
      child: const CircularProgressIndicator(
        color: primaryColor,
      ),
    );
  }
}
