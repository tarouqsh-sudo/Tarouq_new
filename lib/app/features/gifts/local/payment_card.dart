import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        width: 80.w,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xff5163BF))),
        child: ListTile(
          contentPadding: const EdgeInsets.all(10),
          leading: const CircleAvatar(
            radius: 30,
            backgroundImage: CachedNetworkImageProvider(
                "https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg"),
          ),
          title: Texts.headlineSmall("فيزا", color: blackColor),
          subtitle:
              Texts.headlineSmall("ماستر كارد", color: secondaryGrayColor),
          trailing:
              Texts.headlineSmall('758964.10', color: const Color(0xff5163BF)),
        ),
      ),
    );
  }
}
