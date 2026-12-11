import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/styles/style.dart';

import '../../model/drawer_item_model.dart';

class DrawerItemWidget extends StatelessWidget {
  final DrawerItemModel drawerItemModel;
  final int index;

  final bool isActive;
  final void Function() onPress;

  const DrawerItemWidget(
      {super.key,
      required this.drawerItemModel,
      required this.index,
      required this.isActive,
      required this.onPress});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 20, bottom: 10),
      child: InkWell(
        onTap: onPress,
        child: SizedBox(
          height: 15.w,
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            clipBehavior: Clip.none,
            children: [
              AnimatedPositionedDirectional(
                duration: const Duration(seconds: 1),
                height: 15.w,
                start: !isActive ? -70.w : 0,
                width: isActive ? 70.w : 0,
                curve: Curves.easeInOutCubicEmphasized,
                child: AnimatedOpacity(
                  duration: const Duration(seconds: 1),
                  opacity: isActive ? 1 : 0,
                  child: RotatedBox(
                    quarterTurns: 2,
                    child: CustomPaint(
                      painter: RoundedBorderPainter(),
                      child: Container(
                        alignment: Alignment.center,
                      ),
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 12.w,
                width: 70.w,
                child: Text(
                  drawerItemModel.title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium!
                      .copyWith(color: isActive ? Colors.white : primaryColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoundedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = secondaryColor
      ..style = PaintingStyle.fill
      ..strokeWidth = 3.0;

    final path = Path()
      ..moveTo(0, 20)
      ..lineTo(0, size.height - 20)
      ..quadraticBezierTo(0, size.height, 20, size.height)
      ..lineTo(size.width - 13, size.height)
      ..quadraticBezierTo(size.width, size.height, size.width, size.height + 13)
      ..lineTo(size.width, -13)
      ..quadraticBezierTo(size.width, 0, size.width - 13, 0)
      ..lineTo(20, 0)
      ..quadraticBezierTo(0, 0, 0, 20)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
