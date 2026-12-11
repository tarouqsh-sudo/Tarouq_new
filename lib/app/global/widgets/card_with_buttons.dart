import 'package:tarouq/app/global/widgets/presence_dot.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/app/global/widgets/username_text.dart';

class CardWithButtons extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget thirdLineWidget;
  final Widget? trailing;
  final String imageUrl;
  final double? imageRadius;
  final Color? subtitleColor;
  final bool withMask;
  final String? subtitleFontFamily;

  /// Shows the online dot on the avatar for this user.
  final String? presenceUserId;

  /// Online state from REST for [presenceUserId], until the socket answers.
  final bool? initialOnline;

  /// Shown as @username under the title.
  final String? username;

  /// A tap on the card (the picture, the name or the text), e.g. to open
  /// the person's profile. Its buttons keep their own taps.
  final VoidCallback? onTap;
  const CardWithButtons(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.thirdLineWidget,
      this.trailing,
      required this.imageUrl,
      this.imageRadius,
      this.subtitleColor,
      this.withMask = false,
      this.subtitleFontFamily = AppConstants.appfontFamily1,
      this.presenceUserId,
      this.initialOnline,
      this.username,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 0.5.h, horizontal: 2.w),
      child: Card(
        elevation: withMask ? 0 : null,
        color: whiteColor,
        child: Stack(
          children: [
            Visibility(
              visible: withMask,
              child: Image.asset(
                AppAssets.cardMask3,
                alignment: Alignment.center,
                width: MediaQuery.of(context).size.width,
                // height: MediaQuery.of(context).size.height,
              ),
            ),
            ListTile(
              onTap: onTap,
              dense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 1.w),
              isThreeLine: true,
              leading: presenceUserId == null
                  ? AppCachedImage(
                      url: imageUrl,
                      radius: 30,
                      isCircular: true,
                      fit: BoxFit.fill)
                  : WithPresence(
                      userId: presenceUserId!,
                      initialOnline: initialOnline,
                      child: AppCachedImage(
                          url: imageUrl,
                          radius: 30,
                          isCircular: true,
                          fit: BoxFit.fill),
                    ),
              title: username == null
                  ? Texts.headlineMedium(title)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Texts.headlineMedium(title),
                        UsernameText(username!),
                      ],
                    ),
              trailing: trailing,
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Texts.small(subtitle,
                      color: subtitleColor ?? secondaryGrayColor,
                      fontFamily: subtitleFontFamily,maxLines: 3,overflow: TextOverflow.ellipsis),
                  thirdLineWidget
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
