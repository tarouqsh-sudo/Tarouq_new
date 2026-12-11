import 'package:flutter/cupertino.dart';
import 'package:readmore/readmore.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_image.dart';

class PostContent extends StatelessWidget {
  const PostContent({super.key, required this.post});

  final PostModel post;

  @override
  Widget build(BuildContext context) {
    return Positioned(
        bottom: 10.h,
        right: 10,
        child: SizedBox(
          width: 83.w,
          height: 40.h,
          child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
            return Stack(
              children: [
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The author's picture and name open their profile.
                      GestureDetector(
                        onTap: () => openUserProfile(context, post.userId),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppCachedImage(
                                url: post.userImage, isCircular: true),
                            SizedBox(width: 2.w),
                            Texts.headlineMedium(post.userName,
                                color: whiteColor),
                          ],
                        ),
                      ),
                      SizedBox(height: 1.h),
                      Container(
                          decoration: const BoxDecoration(),
                          constraints: BoxConstraints(
                              maxHeight: constraints.maxHeight * 0.5,
                              maxWidth: constraints.maxWidth * 1),
                          clipBehavior: Clip.hardEdge,
                          child: SingleChildScrollView(
                            padding: EdgeInsets.only(right: 10.w),
                            child: ReadMoreText(post.content ?? '',
                                preDataTextStyle:
                                    const TextStyle(color: whiteColor),
                                style: TextStyle(
                                    color: whiteColor, fontSize: 16.sp),
                                trimMode: TrimMode.Line,
                                trimCollapsedText: 'قراءة المزيد',
                                trimExpandedText: ' عرض الاقل',
                                lessStyle: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: secondaryColor),
                                moreStyle: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: secondaryColor)),
                          )),
                    ],
                  ),
                ),
              ],
            );
          }),
        ));
  }
}
