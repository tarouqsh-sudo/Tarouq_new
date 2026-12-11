import 'package:flutter/material.dart';

class CircularSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const CircularSlider({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      width: 60,
      child: CircularProgressIndicator(
        value: value,
        backgroundColor: Colors.grey[300],
        valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
        strokeWidth: 8,
      ),
    );
  }
}