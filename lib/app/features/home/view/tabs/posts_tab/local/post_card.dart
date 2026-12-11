import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_image.dart';

class PostCard extends StatelessWidget {
  final PostModel item;
  final int index;
  final Future Function() onTap;
  const PostCard({
    super.key,
    required this.item,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AppCachedImage(
              url: item.mediaType == BlogModelMediaType.image
                  ? item.media
                  : item.thumbnail,
              radius: 0),
          Padding(
              padding: const EdgeInsets.all(2.0),
              child: SvgPicture.asset(
                  item.mediaType == BlogModelMediaType.video
                      ? AppAssets.gridIconVideo
                      : AppAssets.gridIconImage,
                  height: 2.h)),
          Positioned(
              bottom: 2,
              left: 2,
              child: Row(
                children: [
                  Texts.xSmall(item.visitors.toString(),
                      style: TextStyle(fontSize: 14.sp, color: whiteColor)),
                  SizedBox(width: 1.w),
                  SvgPicture.asset(AppAssets.gridIconPlay, height: 1.5.h),
                ],
              )),
        ],
      ),
    );
  }
}
