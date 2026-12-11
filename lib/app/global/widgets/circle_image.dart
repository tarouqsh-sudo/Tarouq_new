import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

/// A 40 px round picture with a white ring. A missing or broken picture
/// shows the app's placeholder (39a: images may be null, and a replaced
/// picture's old URL answers 404).
class CircleImage extends StatelessWidget {
  final String? url;
  const CircleImage({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    final placeholder = Image.asset(AppAssets.fillLogo, fit: BoxFit.cover);
    final link = url;
    return Container(
      width: 40,
      height: 40,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: Color(0xff7c94b6),
        borderRadius: BorderRadius.all(Radius.circular(50.0)),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(50.0)),
        border: Border.all(color: whiteColor, width: 2.0),
      ),
      child: link == null || link.isEmpty
          ? placeholder
          : CachedNetworkImage(
              imageUrl: link,
              fit: BoxFit.cover,
              placeholder: (_, __) => placeholder,
              errorWidget: (_, __, ___) => placeholder,
            ),
    );
  }
}
