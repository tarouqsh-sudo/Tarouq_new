import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/local/home_slider.dart';

/// The duel's banner: only its picture. What used to sit on it moved out
/// so the picture stays clean: the host's start and resume are in the
/// status bar, stop, inviting and the theme in the ⋯ menu, and who's
/// watching in the top bar.
class GroupHeaderSection extends StatelessWidget {
  const GroupHeaderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 1.6.h),
      child: const HomeSlider(
        autoPlay: false,
        showTryAgain: false,
        ratio: 10 / 3.3,
        imageList: [
          'https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg',
          "https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg",
          "https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg"
        ],
      ),
    );
  }
}
