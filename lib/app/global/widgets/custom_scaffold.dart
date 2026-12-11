import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/features/home/view/local/nav_bar.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

class CustomScaffold extends StatelessWidget {
  final Widget? body;
  final Color? backgroundColor;
  final bool withGradientBackground;
  final Widget? bottomSheet;
  final bool withAppbar;
  final PreferredSizeWidget? customAppbar;
  final String? titleAppbar;
  final TextStyle? titleAppbarTextStyle;
  final bool? centerTitleAppBar;
  final Widget? leadingAppBar;
  final double? leadingWidth;

  final List<Widget>? actionsAppBar;
  final PreferredSizeWidget? bottom;
  final Widget? drawer;
  final bool withNavBar;
  final int? selectedNavbarIndex;
  final Function(int)? navbarOnTap;
  final bool? withBackground;
  final bool? resizeToAvoidBottomInset;
  final double? toolbarHeight;
  final bool isOutsideHome;
  final Function()? leadingOnPressed;

  /// A tap on [titleAppbar], e.g. a chat's name opening the profile.
  final VoidCallback? onTitleTap;

  /// A line under [titleAppbar], e.g. a chat peer's "last seen".
  final Widget? subtitleAppbar;

  /// The body runs down into the bottom inset (under the home indicator)
  /// instead of stopping above it; the body keeps its own gap there.
  final bool extendBodyIntoBottomInset;
  const CustomScaffold({
    super.key,
    this.body,
    this.backgroundColor,
    this.withGradientBackground = true,
    this.bottomSheet,
    this.withAppbar = false,
    this.titleAppbar,
    this.centerTitleAppBar,
    this.leadingAppBar,
    this.actionsAppBar,
    this.titleAppbarTextStyle,
    this.withNavBar = false,
    this.bottom,
    this.customAppbar,
    this.drawer,
    this.selectedNavbarIndex,
    this.navbarOnTap,
    this.withBackground = true,
    this.resizeToAvoidBottomInset = true,
    this.leadingWidth,
    this.toolbarHeight,
    this.isOutsideHome = true,
    this.leadingOnPressed,
    this.onTitleTap,
    this.subtitleAppbar,
    this.extendBodyIntoBottomInset = false,
  });

  /// [title] with [subtitleAppbar] under it, when there is one.
  Widget _withSubtitle(Widget title) => subtitleAppbar == null
      ? title
      : Column(
          mainAxisSize: MainAxisSize.min,
          // Under a title on the start side, the line starts there too.
          crossAxisAlignment: centerTitleAppBar == false
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [title, subtitleAppbar!],
        );

  @override
  Widget build(BuildContext context) {
    if ((titleAppbar != null ||
            leadingAppBar != null ||
            centerTitleAppBar != null ||
            actionsAppBar != null) &&
        withAppbar == false) {
      assert(false, 'must be withAppbar = true');
    }
    if (customAppbar != null &&
        (titleAppbar != null ||
            leadingAppBar != null ||
            centerTitleAppBar != null ||
            actionsAppBar != null)) {
      assert(false, 'customAppbar != null');
    }
    return Container(
      color: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
      child: Stack(
        children: [
          Visibility(
            visible: withBackground == true,
            child: Opacity(
              opacity: .1,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  PositionedDirectional(
                    start: -58.w,
                    end: 4.w,
                    child: Image.asset(
                      AppAssets.arabicDecorationUpImage,
                      height: 50.3.h,
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 0,
                    start: -58.w,
                    end: 4.w,
                    child: Image.asset(
                      AppAssets.arabicDecorationDownImage,
                      height: 50.3.h,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Scaffold(
              drawer: drawer,
              extendBody: true,
              bottomNavigationBar: withNavBar
                  ? Navbar(
                      selected: selectedNavbarIndex,
                      onTap: navbarOnTap,
                      isOutsideHome: isOutsideHome,
                      bottomInset: MediaQuery.of(context).padding.bottom,
                    )
                  : null,
              backgroundColor: Colors.transparent,
              resizeToAvoidBottomInset: resizeToAvoidBottomInset,
              appBar: withAppbar
                  ? customAppbar ??
                      AppBar( 
                        toolbarHeight: toolbarHeight,
                        centerTitle: centerTitleAppBar ?? true,
                        actions: actionsAppBar,
                        backgroundColor: Colors.transparent,
                        surfaceTintColor: Colors.transparent,
                        automaticallyImplyLeading: true,
                        bottom: bottom,
                        leadingWidth: leadingWidth,
                        leading: context.canPop()
                            ? leadingAppBar ??
                                IconButton(
                                  onPressed: () {
                                    leadingOnPressed != null
                                        ? leadingOnPressed!()
                                        : Navigator.pop(context);
                                  },
                                  icon: SvgPicture.asset(
                                    AppAssets.backIcon,
                                    width: 30,
                                    height: 30,
                                  ),
                                )
                            : null,
                        title: titleAppbar != null
                            ? _withSubtitle(onTitleTap == null
                                ? Texts.headlineLarge(titleAppbar!,
                                    color: primaryColor,
                                    style: titleAppbarTextStyle)
                                : GestureDetector(
                                    onTap: onTitleTap,
                                    child: Texts.headlineLarge(titleAppbar!,
                                        color: primaryColor,
                                        style: titleAppbarTextStyle)))
                            : Image.asset(
                                AppAssets.appLogo,
                                width: 72,
                                height: 72,
                              ),
                      )
                  : null,
              bottomSheet: bottomSheet,
              body: 
              SafeArea(
                top: false,
                bottom: !extendBodyIntoBottomInset,
                maintainBottomViewPadding: true,
                child: Stack(
                  // The tint below may reach past the safe area.
                  clipBehavior: Clip.none,
                  children: [
                    // Keeps this stack full-size, as the tint did when it
                    // wasn't positioned.
                    const SizedBox.expand(),
                    if (withAppbar == false)
                      Opacity(
                        opacity: .1,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            PositionedDirectional(
                              start: -58.w,
                              end: 4.w,
                              child: Image.asset(
                                AppAssets.arabicDecorationUpImage,
                                height: 50.3.h,
                              ),
                            ),
                            PositionedDirectional(
                              bottom: 0,
                              start: -58.w,
                              end: 4.w,
                              child: Image.asset(
                                AppAssets.arabicDecorationDownImage,
                                height: 50.3.h,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // The tint runs down to the bottom edge, under the home
                    // indicator too, so no light strip shows below the
                    // content on screens without a nav bar.
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      bottom: extendBodyIntoBottomInset
                          ? 0
                          : -MediaQuery.viewPaddingOf(context).bottom,
                      child: Container(
                      decoration: BoxDecoration(
                        gradient: withGradientBackground == true
                            ? LinearGradient(
                                tileMode: TileMode.mirror,
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  primaryColor.withOpacity(.3),
                                  thirdColor.withOpacity(.3),
                                  whiteColor.withOpacity(.1)
                                ],
                              )
                            : null,
                      ),
                    ),
                    ),
                    body ?? const SizedBox.shrink(),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
