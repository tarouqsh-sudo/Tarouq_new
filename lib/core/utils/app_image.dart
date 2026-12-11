import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';

class AppCachedImage extends StatelessWidget {
  final String? url;
  final double? radius;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final bool shimmerPlaceHolder;
  final bool isCircular;

  const AppCachedImage(
      {super.key,
      this.url,
      this.radius,
      this.fit,
      this.width,
      this.height,
      this.shimmerPlaceHolder = false,
      this.isCircular = false});

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
        width: width,
        height: height,
        imageUrl: url ?? "",
        fit: fit ?? BoxFit.scaleDown,
        imageBuilder: (context, imageProvider) => isCircular
            ? CircleAvatar(
                radius: radius,
                backgroundImage: imageProvider,
              )
            : Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).dialogBackgroundColor,
                  borderRadius: BorderRadius.circular(radius ?? 10),
                  image: DecorationImage(
                      image: imageProvider, fit: fit ?? BoxFit.cover),
                ),
              ),
        placeholder: (context, url) => shimmerPlaceHolder
            ? ShimmerWidget(
                type: ShimmerType.single, height: height, width: width)
            : isCircular
                ? LoadingWidget(size: 16.sp)
                : Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).dialogBackgroundColor,
                      borderRadius: BorderRadius.circular(radius ?? 10),
                      image: DecorationImage(
                          image: const AssetImage(AppAssets.appLogo),
                          fit: fit ?? BoxFit.scaleDown),
                    ),
                  ),
        errorWidget: (context, url, error) => isCircular
            ? CircleAvatar(
                radius: radius,
                child: SvgPicture.asset(AppAssets.personNotFillIcon,
                    color: whiteColor)
                //backgroundImage: const AssetImage(AppAssets.fillLogo),
                )
            : Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).dialogBackgroundColor,
                  borderRadius: BorderRadius.circular(radius ?? 10),
                  image: DecorationImage(
                      image: const AssetImage(AppAssets.appLogo),
                      fit: fit ?? BoxFit.scaleDown),
                ),
              ));
  }
}
