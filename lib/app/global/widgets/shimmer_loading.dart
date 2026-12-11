import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:shimmer/shimmer.dart';
import 'package:tarouq/core/styles/style.dart';

enum ShimmerType {
  verticalList,
  horizontalList,
  grid,
  gridWithBanner,
  listTile,
  single,
  group // Add new type
}

class ShimmerWidget extends StatelessWidget {
  final int itemCount;
  final ShimmerType type;
  final double? height;
  final double? width;
  final EdgeInsets? padding;
  const ShimmerWidget(
      {super.key,
      this.itemCount = 10,
      required this.type,
      this.height,
      this.width,
      this.padding});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
        baseColor: sixColor,
        highlightColor: sevenColor.withOpacity(.3),
        enabled: true,
        child: _buildShimmerContent());
  }

  Widget _buildShimmerContent() {
    switch (type) {
      case ShimmerType.listTile:
        return _buildListTileShimmer();
      case ShimmerType.verticalList:
        return _buildVerticalListShimmer();
      case ShimmerType.horizontalList:
        return _buildHorizontalListShimmer();
      case ShimmerType.grid:
        return _buildGridShimmer();
      case ShimmerType.gridWithBanner:
        return _buildGridWithBannerShimmer();
      case ShimmerType.single:
        return _buildShimmerItem(
            height: height, width: width, padding: padding ?? EdgeInsets.zero);
      case ShimmerType.group:
        return _buildGroupShimmer();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildGroupShimmer() {
    return Column(
      children: [
        _buildShimmerItem(
            height: 12.h,
            width: 90.w,
            padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0)),
        Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 3.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildShimmerItem(height: 4.h, width: 23.w),
                  _buildShimmerItem(height: 4.h, width: 23.w)
                ],
              ),
            ),
            _buildShimmerItem(
                height: 34.h, width: 65.w, padding: EdgeInsets.zero)
          ],
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 3.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildShimmerItem(height: 4.h, width: 23.w),
              _buildShimmerItem(height: 4.h, width: 23.w),
            ],
          ),
        ),
        Container(
          margin: EdgeInsets.symmetric(vertical: 1.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildShimmerItem(
                  height: 7.h, width: 7.h, radius: BorderRadius.circular(40)),
              _buildShimmerItem(
                  height: 7.h, width: 7.h, radius: BorderRadius.circular(40)),
              _buildShimmerItem(
                  height: 7.h, width: 7.h, radius: BorderRadius.circular(40)),
              _buildShimmerItem(
                  height: 7.h, width: 7.h, radius: BorderRadius.circular(40)),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 3,
              itemBuilder: (context, index) => Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5.w),
                    child: _buildListTileShimmer(),
                  )),
        ),
      ],
    );
  }

  Widget _buildVerticalListShimmer() {
    return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        itemBuilder: (context, index) =>
            _buildShimmerItem(height: height, width: width));
  }

  Widget _buildHorizontalListShimmer() {
    return ListView.builder(
      shrinkWrap: true,
      scrollDirection: Axis.horizontal,
      itemCount: itemCount,
      itemBuilder: (context, index) =>
          _buildShimmerItem(width: width ?? 45.w, height: height),
    );
  }

  Widget _buildGridShimmer() {
    return GridView.builder(
        shrinkWrap: true,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, childAspectRatio: 3 / 4),
        itemCount: itemCount,
        itemBuilder: (context, index) => _buildShimmerItem(
            height: height,
            width: width,
            padding: const EdgeInsets.all(1),
            radius: BorderRadius.circular(1)));
  }

  Widget _buildGridWithBannerShimmer() {
    return Column(
      children: [
        _buildShimmerItem(height: 15.h, width: 90.w),
        Expanded(
          child: GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, childAspectRatio: 3 / 4),
              itemCount: itemCount,
              itemBuilder: (context, index) => _buildShimmerItem(
                  height: height,
                  width: width,
                  padding: EdgeInsets.all(1),
                  radius: BorderRadius.circular(1))),
        ),
      ],
    );
  }

  Widget _buildShimmerItem(
      {double? height,
      double? width,
      EdgeInsets? padding,
      BorderRadius? radius}) {
    return Padding(
      padding: padding ?? const EdgeInsets.all(8.0),
      child: Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: radius ?? BorderRadius.circular(8))),
    );
  }

  Widget _buildListTileShimmer() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (context, index) => Divider(
        color: secondaryGrayColor.withOpacity(0.5),
        endIndent: 1.w,
        indent: 1.w,
      ),
      itemBuilder: (context, index) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 120,
              height: 16,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            SizedBox(height: 8),
            Container(
              width: 80,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
        trailing: Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          child: Container(
            width: 50,
            height: 12,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
}
