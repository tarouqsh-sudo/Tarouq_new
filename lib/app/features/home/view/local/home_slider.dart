import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/cubit/home_cubit.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_image.dart';

class HomeSlider extends StatefulWidget {
  const HomeSlider({
    super.key,
    required this.imageList,
    this.onPageChanged,
    this.autoPlay = true,
    this.ratio = 4 / 1.5,
    this.showTryAgain = true,
  });
  final List<String> imageList;
  final bool autoPlay;
  final double ratio;
  final Function(int, CarouselPageChangedReason)? onPageChanged;

  /// Whether a failed fetch shows its error and "إعادة المحاولة". The duel
  /// header doesn't: its host buttons sit on the banner, so it keeps the
  /// banner's place with the image placeholder while HomeCubit tries again.
  final bool showTryAgain;

  @override
  State<HomeSlider> createState() => _HomeSliderState();
}

class _HomeSliderState extends State<HomeSlider> {
  int currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // The banners failed earlier: try again now that a slider shows them.
    context.read<HomeCubit>().retryBanner();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        switch (state.bannerStatus) {
          case Status.loading:
            return 
            ShimmerWidget(
                type: ShimmerType.single,
                height: 20.h,
                width: 90.w,
                padding: EdgeInsets.symmetric(horizontal: 2.w));
          case Status.failed:
            return widget.showTryAgain
                ? TryAgain(error: state.e, onPressed: () => fetch(context))
                : _placeholder(context);
          case _:
            return Visibility(
              visible: state.bannerList.isNotEmpty,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 2.w),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: 1.w),
                        Image.asset(AppAssets.verticalLogo, scale: 3.5),
                        Expanded(
                          child: CarouselSlider(
                            options: CarouselOptions(
                              aspectRatio: widget.ratio,
                              // height: 20.h,
                              autoPlay: widget.autoPlay,
                              enlargeCenterPage: false,
                              viewportFraction: 1,
                              // initialPage: 1,
                              onPageChanged: (index, reason) {
                                // widget.onPageChanged(index, reason);
                                setState(() {
                                  currentIndex = index;
                                });
                              },
                            ),
                            items: List.generate(
                              state.bannerList.length,
                              (index) => Padding(
                                padding: EdgeInsets.symmetric(horizontal: 1.w),
                                child: Container(
                                  width: double.maxFinite,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: blackColor.withOpacity(0.3)),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(9),
                                    child: AppCachedImage(
                                        url: state.bannerList[index].media,
                                        //url:
                                        //    "https://picsum.photos/500?random=$index",
                                        fit: BoxFit.fitWidth),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    //Todo: put it in a botoom of stack not in column
                    Positioned(
                      bottom: -10,
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (int i = 0; i < state.bannerList.length; i++)
                              Padding(
                                padding: EdgeInsets.only(
                                    left: 1.w, right: 1.w, top: 1.h),
                                child: Container(
                                    height: 6,
                                    width: 6,
                                    decoration: BoxDecoration(
                                        color: i == currentIndex
                                            ? primaryColor
                                            : whiteColor,
                                        borderRadius:
                                            BorderRadius.circular(5))),
                              )
                          ]),
                    )
                  ],
                ),
              ),
            );
        }
      },
    );
  }

  Future<void> fetch(BuildContext context) =>
      context.read<HomeCubit>().fetchBanner();

  /// The banner's place, as a banner whose picture can't load (the app
  /// logo), the same size as the slider.
  Widget _placeholder(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: 2.w),
        child: Row(
          children: [
            SizedBox(width: 1.w),
            Image.asset(AppAssets.verticalLogo, scale: 3.5),
            Expanded(
              child: AspectRatio(
                aspectRatio: widget.ratio,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 1.w),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).dialogBackgroundColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: blackColor.withOpacity(0.3)),
                      image: const DecorationImage(
                          image: AssetImage(AppAssets.appLogo),
                          fit: BoxFit.scaleDown),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
