import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/styles/style.dart';

/// A round button on the carpet (خلوها, موال): the colour as a soft
/// gradient with a white rim, a light sheen on top and a shadow under it,
/// so it reads as a button lying on the carpet.
class SmallCircleButton extends StatelessWidget {
  final String title;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onPressed;

  const SmallCircleButton({
    super.key,
    required this.title,
    required this.backgroundColor,
    this.foregroundColor = whiteColor,
    this.onPressed,
  });

  /// The circle's size; a stand-in for a hidden button keeps it.
  static double get size => 6.h;

  @override
  Widget build(BuildContext context) {
    final d = size;
    final top = Color.lerp(backgroundColor, Colors.white, 0.28)!;
    final bottom = Color.lerp(backgroundColor, Colors.black, 0.22)!;
    return ZoomIn(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 0.5.h),
        child: SizedBox.square(
          dimension: d,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [top, bottom],
              ),
              border:
                  Border.all(color: Colors.white.withOpacity(0.9), width: 2),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4)),
                BoxShadow(
                    color: backgroundColor.withOpacity(0.45),
                    blurRadius: 14,
                    spreadRadius: 1),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                splashColor: Colors.white.withOpacity(0.25),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // The sheen on the top half.
                    Positioned(
                      top: d * 0.06,
                      left: d * 0.16,
                      right: d * 0.16,
                      height: d * 0.4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(d)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withOpacity(0.32),
                              Colors.white.withOpacity(0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      style: Ts.bodySmall.copyWith(
                        fontSize: 14.5.sp,
                        height: 1.1,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w800,
                        color: foregroundColor,
                        shadows: [
                          Shadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 3,
                              offset: const Offset(0, 1)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
