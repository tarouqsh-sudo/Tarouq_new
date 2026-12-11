import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/utils/app_constants.dart';

import '../../main.dart';

// 33572c
const Color primaryColor = Color(0xff135D59);
const Color secondaryColor = Color(0xff669694);
const Color thirdColor = Color(0xffFFF5D8);
const Color fourColor = Color(0xff3D7A76);
const Color sixColor = Color(0xffE3ECEB);
const Color sevenColor = Color(0xffACC6C4);
const Color whiteColor = Color(0xffE3ECEB);
const Color blackColor = Color(0xFF000000);
const Color redColor = Color(0xffED1010);
Color primaryGrayColor = const Color(0xffC6C6C6);
Color secondaryGrayColor = const Color(0xff89959F);
Color thirdGrayColor = const Color(0xffFFFAEA);
Color fourGreyColor = const Color(0xff949494);

ThemeData appTheme() {
  return ThemeData(
    canvasColor: const Color(0xffF5F5F5),
    primaryColor: primaryColor,
    scaffoldBackgroundColor: const Color(0xffFFFFFF),
    fontFamily: AppConstants.appfontFamily1,
    appBarTheme: const AppBarTheme(
      titleSpacing: 0,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0.0,
    ),
    colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: primaryColor,
        onPrimary: whiteColor,
        secondary: primaryColor,
        //for selectedRadioList
        onSecondary: secondaryColor,
        error: Colors.red,
        onError: Colors.red,
        surface: Colors.white,
        onSurface: primaryColor),
    //for datePicker background

    textTheme: TextTheme(
      //Body
      bodySmall: TextStyle(
          color: Colors.black, fontWeight: FontWeight.normal, fontSize: 15.px),
      bodyMedium: TextStyle(
          color: Colors.black, fontWeight: FontWeight.normal, fontSize: 18.px),
      bodyLarge: TextStyle(
          color: Colors.black, fontWeight: FontWeight.bold, fontSize: 21.px),
      //Headline
      headlineSmall: TextStyle(
          color: Colors.black, fontWeight: FontWeight.w400, fontSize: 17.px),
      headlineMedium: TextStyle(
          color: Colors.black, fontWeight: FontWeight.normal, fontSize: 19.px),
      headlineLarge: TextStyle(
          color: Colors.black, fontWeight: FontWeight.normal, fontSize: 22.px),
      //Display
      //To override when we need it
    ),
  );
}

class Ts {
  static TextTheme textTheme =
      Theme.of(MyApp.navigatorKey.currentState!.context).textTheme;
  static TextStyle bodySmall = textTheme.bodySmall!;
  static TextStyle bodyMedium = textTheme.bodyMedium!;
  static TextStyle bodyLarge = textTheme.bodyLarge!;

  static TextStyle headlineSmall = textTheme.headlineSmall!;
  static TextStyle headlineMedium = textTheme.headlineMedium!;
  static TextStyle headlineLarge = textTheme.headlineLarge!;
}
