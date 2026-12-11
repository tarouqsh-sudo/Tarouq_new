import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

import '../../cubit/home_cubit.dart';

class Navbar extends StatefulWidget {
  final int? selected;
  final Function(int)? onTap;
  final Color? backgroundColor;
  final bool isOutsideHome;
  final double bottomInset;

  const Navbar(
      {super.key,
      this.selected,
      this.onTap,
      this.backgroundColor = primaryColor,
      this.isOutsideHome = true,
      this.bottomInset = 0.0});

  @override
  State<Navbar> createState() => _NavbarState();
}

class _NavbarState extends State<Navbar> {
  void passTheData(int index) async {
    if (index == 3) {
      if (await context.isGuestUser() == null) {
        if (widget.isOutsideHome) {
          context.popUntil(HomeWrapper.routeName, onComplete: () {
            if (!mounted) return;
            context.read<HomeCubit>().dashboardCTRL.jumpToPage(index);
          }, checkRoot: true);
        } else {
          context.read<HomeCubit>().dashboardCTRL.jumpToPage(index);
        }
      }
    } else {
      if (widget.onTap != null) {
        widget.onTap!(index);
      } else if (widget.isOutsideHome) {
        context.popUntil(
          HomeWrapper.routeName,
          onComplete: () {
            if (!mounted) return;
            context.read<HomeCubit>().dashboardCTRL.jumpToPage(index);
          },
          checkRoot: true,
        );
      } else {
        context.read<HomeCubit>().dashboardCTRL.jumpToPage(index);
      }
    }
  }

  int? selectedIndex;

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.selected ?? 0;
    final controller = context.read<HomeCubit>().dashboardCTRL;
    if (controller.hasClients && controller.position.haveDimensions) {
      selectedIndex = controller.page?.toInt() ?? 0;
    }

    controller.addListener(() {
      if (mounted) {
        setState(() {
          selectedIndex = controller.page?.toInt() ?? selectedIndex;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(15), topRight: Radius.circular(15)),
        color: widget.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            spreadRadius: 2,
            blurRadius: 0.6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      height: 8.h + widget.bottomInset,
      padding: EdgeInsets.fromLTRB(2.w, 0, 2.w, widget.bottomInset),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children:
              List.generate(navItems.length, (index) => buildNavItem(index))),
    );
  }

  buildNavItem(index) {
    bool isSelected = selectedIndex == index;
    return InkWell(
      onTap: () => passTheData(index),
      child: Container(
          padding:
              isSelected ? const EdgeInsets.symmetric(horizontal: 0) : null,
          decoration: BoxDecoration(
              color: isSelected ? thirdGrayColor : null,
              borderRadius: BorderRadius.circular(10)),
          // width: 15.w,
          height: 7.h,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                height: 3.h,
                child: isSelected
                    ? navItems[index].selectedIcon
                    : navItems[index].unSelectedIcon,
              ),
              SizedBox(height: 1.h),
              SizedBox(
                width: 20.w,
                height: 2.h,
                child: Texts.xSmall(navItems[index].name,
                    textAlign: TextAlign.center,
                    style: Ts.bodySmall.copyWith(
                        fontSize: 12,
                        color: isSelected ? blackColor : whiteColor)),
              )
            ],
          )),
    );
  }
}

class NavItem {
  final String name;
  final Widget selectedIcon;
  final Widget unSelectedIcon;

  NavItem({
    required this.name,
    required this.selectedIcon,
    required this.unSelectedIcon,
  });
}

List<NavItem> navItems = [
  NavItem(
    name: "الرئيسية",
    selectedIcon:
        SvgPicture.asset(AppAssets.home, color: blackColor, height: 20),
    unSelectedIcon:
        SvgPicture.asset(AppAssets.home, color: whiteColor, height: 20),
  ),
  NavItem(
      name: "المدونة",
      selectedIcon: const Icon(Icons.newspaper, color: blackColor),
      unSelectedIcon: const Icon(Icons.newspaper, color: whiteColor)),
  NavItem(
      name: "ساحات المحاورة",
      selectedIcon: SvgPicture.asset(AppAssets.competition, color: blackColor),
      unSelectedIcon:
          SvgPicture.asset(AppAssets.competition, color: whiteColor)),
  NavItem(
      name: "الحساب",
      selectedIcon:
          SvgPicture.asset(AppAssets.personNotFillIcon, color: blackColor),
      unSelectedIcon:
          SvgPicture.asset(AppAssets.personNotFillIcon, color: whiteColor)),
];
