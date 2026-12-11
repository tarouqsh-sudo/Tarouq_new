import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/utils/app_constants.dart';

import '../../../../core/styles/style.dart';

class EarningsListTile extends StatelessWidget {
  const EarningsListTile({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 2.w),
      child: Card(
        elevation: 1,
        color: whiteColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 1.w, vertical: 2.h),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundImage: CachedNetworkImageProvider(
                    "https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg"),
              ),
              SizedBox(width: 2.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Texts.headlineSmall('قاسم حازم',
                            color: primaryColor,
                            fontFamily: AppConstants.appfontFamily2),
                        const Spacer(),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2.w),
                          child: Texts.small('2/2/2024',
                              color: secondaryGrayColor,
                              fontFamily: AppConstants.appfontFamily2),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Texts.xSmall('ارسل هدية 20',
                            color: primaryColor,
                            fontFamily: AppConstants.appfontFamily2),
                        const Icon(Icons.diamond_outlined,
                            size: 15, color: primaryColor),
                      ],
                    ),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 1.w),
                        height: 2.5.h,
                        child: ElevatedButton(
                          onPressed: () {},
                          child: Texts.xSmall('ارسل له تحية',
                               color: whiteColor,
                              fontFamily: AppConstants.appfontFamily2),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            minimumSize: const Size(20, 20),
                          ),
                        ),
                      ),
                    ])
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
