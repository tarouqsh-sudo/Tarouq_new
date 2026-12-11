import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_image.dart';

class GroupCardBackground extends StatefulWidget {
  final GroupModel group;
  const GroupCardBackground({super.key, required this.group});

  @override
  State<GroupCardBackground> createState() => _GroupCardBackgroundState();
}

class _GroupCardBackgroundState extends State<GroupCardBackground> {
  bool isFav = false;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 1.w),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        child: AspectRatio(
          aspectRatio: 19 / 6,
          child: Stack(
            fit: StackFit.expand,
            // alignment: Alignment.center,
            children: [
              AppCachedImage(url: widget.group.image),
              Positioned(
                left: -10,
                top: -10,
                child: IconButton(
                    onPressed: () async =>
                        await context.isGuestUser() ??
                        context
                            .read<GroupListCubit>()
                            .toggleFavoriteFromCountedList(widget.group.id,
                                isDelete: widget.group.isFavorite),
                    icon: SvgPicture.asset(
                      widget.group.isFavorite
                          ? AppAssets.favoriteStar
                          : AppAssets.unFavoriteStar,
                      height: 15,
                    )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
