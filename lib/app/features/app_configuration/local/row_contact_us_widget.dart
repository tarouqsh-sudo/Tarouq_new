import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tarouq/core/styles/style.dart';

/// One way to reach us (a phone number, WhatsApp, the website): the icon in a
/// soft circle, the value, and an arrow. Numbers and links are written left
/// to right, in a Latin font: in the app's right-to-left Arabic text "+966…"
/// and "https://…" came out as "966…+" and "https: / /…".
class RowContactUsWidget extends StatelessWidget {
  /// An SVG asset, drawn in the app's primary colour. Or [iconData].
  final String? icon;
  final IconData? iconData;

  final String text;

  final void Function() onTap;

  const RowContactUsWidget(
      {super.key,
      this.icon,
      this.iconData,
      required this.text,
      required this.onTap})
      : assert(icon != null || iconData != null);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryColor.withOpacity(0.08),
              ),
              child: icon != null
                  ? SvgPicture.asset(
                      icon!,
                      width: 18,
                      height: 18,
                      colorFilter:
                          const ColorFilter.mode(primaryColor, BlendMode.srcIn),
                    )
                  : Icon(iconData, size: 20, color: primaryColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                // Next to the icon, on the right.
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // The phone's Latin font: the app's Arabic fonts space
                // ":" "/" "." out ("https: / /test·com"). Roboto on
                // Android; iOS falls back to its system font.
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      fontFamily: 'Roboto',
                      color: Colors.black.withOpacity(0.85),
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Colors.black.withOpacity(0.3)),
          ],
        ),
      ),
    );
  }
}
