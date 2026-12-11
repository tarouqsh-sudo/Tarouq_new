import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/local/search_field.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/app/features/profile/view/profile_screen.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';

import '../../../core/styles/style.dart';
import '../../../core/utils/app_assets.dart';
import 'package:tarouq/app/global/widgets/notifications_bell.dart';

class OurAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Color? barColor;
  final PreferredSizeWidget? bottom;
  final List<Widget>? actions;
  final bool withActions;
  final bool hideBackButton;
  final bool? closeIcon;
  final Color? foregroundColor;
  final bool automaticallyImplyLeading;
  final Widget? leading;
  final String? currentTab;
  final Function(String)? onSearch;
  final VoidCallback? onClear;
  final TextEditingController? controller;

  const OurAppBar({
    super.key,
    this.title,
    this.barColor,
    this.bottom,
    this.withActions = true,
    this.hideBackButton = false,
    this.actions,
    this.closeIcon = false,
    this.foregroundColor = blackColor,
    this.automaticallyImplyLeading = true,
    this.leading,
    this.currentTab,
    this.onSearch,
    this.onClear,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      iconTheme: const IconThemeData(color: primaryColor),
      //for drawer icon theme
      automaticallyImplyLeading: automaticallyImplyLeading,
      elevation: 0,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      title: CustomSearchField(
        onSearch: onSearch,
        onClear: onClear,
        currentTab: currentTab,
        controller: controller,
      ),
      leading: leading ??
          (hideBackButton || !automaticallyImplyLeading
              ? null
              : context.canPop() && automaticallyImplyLeading
                  ? IconButton(
                      onPressed: () => context.pop(),
                      icon: SvgPicture.asset(
                        AppAssets.backIcon,
                        width: 30,
                        height: 30,
                      ),
                    )
                  : null),
      titleSpacing: 0,
      foregroundColor: foregroundColor,
      actions: withActions
          ? [
              SizedBox(width: 1.w),
              CircleAvatar(
                radius: 15,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: () async =>
                      await context.isGuestUser() ??
                      context.go(NotificationScreen.routeName),
                  icon: const NotificationsBellIcon(),
                ),
              ),
              SizedBox(width: 2.w),
              CircleAvatar(
                radius: 15,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: () async =>
                      await context.isGuestUser() ??
                      context.go(ProfileScreen.routeName),
                  icon: const Icon(Icons.person_outline_outlined, size: 20),
                ),
              ),
              SizedBox(width: 2.w),
            ]
          : actions,
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize => Size(double.infinity, bottom != null ? 15.h : 7.h);
}
