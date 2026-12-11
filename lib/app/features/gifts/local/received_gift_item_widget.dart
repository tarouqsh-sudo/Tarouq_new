import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/chats/view/conversation_screen.dart';
import 'package:tarouq/app/features/gifts/model/user_gifts_model.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/routes/routing_models.dart';
import 'package:tarouq/core/utils/app_image.dart';

import '../../../../core/styles/style.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../global/widgets/small_button.dart';
import '../../../global/widgets/texts.dart';

class ReceivedGiftItemWidget extends StatelessWidget {
  final RecievedGiftInfo gift;

  const ReceivedGiftItemWidget({
    super.key,
    required this.gift,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 1.h),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: whiteColor,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.06),
                blurRadius: 6,
                spreadRadius: 0,
                offset: Offset(0, 2))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The sender's picture and name open their profile.
                GestureDetector(
                  onTap: () => openUserProfile(context, gift.fromUser.id),
                  child: AppCachedImage(
                    radius: 30,
                    isCircular: true,
                    url: gift.fromUser.image ?? "",
                  ),
                ),
                SizedBox(width: 2.w),
                GestureDetector(
                  onTap: () => openUserProfile(context, gift.fromUser.id),
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Texts.headlineMedium(
                      gift.fromUser.name,
                      fontFamily: AppConstants.appfontFamily2,
                      color: primaryColor,
                    ),
                    SizedBox(height: .2.h),
                    Row(
                      children: [
                        CachedNetworkImage(imageUrl: gift.gift.icon, width: 4.w),
                        Texts.xSmall(
                          'ارسل ${gift.gift.name} ${gift.gift.diamond}',
                          fontFamily: AppConstants.appfontFamily2,
                          color: primaryColor,
                        ),
                        SizedBox(width: 1.w),
                        SvgPicture.asset(AppAssets.diamondIcon,
                            width: 11, height: 11),
                      ],
                    ),
                  ],
                ),
                ),
              ],
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Texts.xSmall(gift.sentAt,
                    color: blackColor.withOpacity(.5), fontFamily: 'Robot'),
                SmallButton(
                  title: 'ارسل له تحية',
                  onPressed: () {
                    context.go(
                      ConversationScreen.routeName,
                      arguments: ConversationRouteModel(
                        receiverId: gift.fromUser.id.toString(),
                        receiverName: gift.fromUser.name,
                        receiverImage: gift.fromUser.image,
                      ),
                    );
                  },
                  titleFontFamily: AppConstants.appfontFamily2,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
