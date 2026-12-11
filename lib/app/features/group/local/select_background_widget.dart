import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/styles/style.dart';

import '../../../global/widgets/texts.dart';

class SelectThemeWidget extends StatefulWidget {
  final List<Background> images;
  final void Function(List<int> imagesListIds) onSelectTheme;
  final bool isMultiSelect;
  final int? selectedIndex;

  const SelectThemeWidget({
    super.key,
    required this.images,
    required this.onSelectTheme,
    this.isMultiSelect = false,
    this.selectedIndex,
  });

  @override
  State<SelectThemeWidget> createState() => _SelectThemeWidgetState();
}

class _SelectThemeWidgetState extends State<SelectThemeWidget> {
  List<int> imagesListIds = [];

  @override
  void initState() {
    super.initState();
    if (widget.selectedIndex != null) {
      imagesListIds = [widget.selectedIndex!];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 2.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Texts.medium('اختر خلفية مناسبة'),
          SizedBox(height: 1.h),
          SizedBox(
            height: 7.5.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.images.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (!imagesListIds.contains(index)) {
                        if (!widget.isMultiSelect) {
                          imagesListIds = [];
                        }
                        imagesListIds.add(index);
                      } else {
                        imagesListIds.remove(index);
                      }
                      widget.onSelectTheme(imagesListIds);
                    });
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: imagesListIds.contains(index)
                          ? Border.all(color: primaryColor, width: 2)
                          : null,
                    ),
                    child: Padding(
                      padding:
                          EdgeInsets.all(imagesListIds.contains(index) ? 1 : 0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                            imageUrl: widget.images[index].background,
                            fit: BoxFit.fitHeight),
                      ),
                    ),
                  ),
                );
              },
              separatorBuilder: (context, index) => SizedBox(width: 2.w),
            ),
          ),
        ],
      ),
    );
  }
}
