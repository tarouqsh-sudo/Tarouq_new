import 'dart:io';

import 'package:date_picker_plus/date_picker_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/subscription/view/subscription_plans_screen.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/global/widgets/our_dialog.dart';
import '../styles/style.dart';

class AppDialogs {
  static Future<void> failedDialog(
    BuildContext context, {
    bool preventBackword = false,
    String buttonText = 'إلغاء',
    String? contentText,
    String? title,
    CustomDioException? networkError,
    Function? buttonFunc,
  }) {
    return _showDialog(
      context: context,
      description: networkError?.backendError?.errorsString ??
          networkError?.message ??
          contentText!,
      icon: networkError?.icon != null
          ? Icon(networkError?.icon)
          : SvgPicture.asset(AppAssets.error),
      title: title ?? "خطأ",
      color: Colors.white,
      buttonText: buttonText,
      buttonFunc: buttonFunc ?? () => context.pop(),
      preventBackword: preventBackword,
    );
  }

  static Future<void> successDialog(
    BuildContext context, {
    bool preventBackword = false,
    String buttonText = 'نعم',
    required String contentText,
    Function? buttonFunc,
  }) {
    return _showDialog(
      context: context,
      description: contentText,
      icon: SvgPicture.asset(AppAssets.check),
      title: "نجاح",
      color: Colors.white,
      buttonText: buttonText,
      buttonFunc: buttonFunc,
      preventBackword: preventBackword,
    );
  }

  static Future<bool?> generalDialog(
    BuildContext context, {
    bool preventBackword = false,
    double transperntPercent = 0.85,
    String title = '',
    String firstButtonText = 'إلغاء',
    String secondButtonText = "",
    required String contentText,
    Function? secondButtonFunc,
    Function? firstButtonFunc,
    Widget? icon,
    EdgeInsets? padding,
  }) async {
    await _showDialog(
      context: context,
      description: contentText,
      icon: icon ?? SvgPicture.asset(AppAssets.warning),
      title: title,
      color: primaryColor,
      buttonText: firstButtonText,
      buttonFunc: firstButtonFunc ??
          () {
            context.pop();
          },
      preventBackword: preventBackword,
      secondButtonText: secondButtonText,
      secondButtonFunc: secondButtonFunc ??
          () {
            context.pop();
          },
      padding: padding,
      barrierColor: Colors.black.withOpacity(transperntPercent),
    );
    return null;
  }

  static Future<void> _showDialog({
    required BuildContext context,
    required String description,
    required Widget icon,
    required String title,
    required Color color,
    required String buttonText,
    Function? buttonFunc,
    bool preventBackword = false,
    String? secondButtonText,
    Function? secondButtonFunc,
    EdgeInsets? padding,
    Color? barrierColor,
  }) {
    return showGeneralDialog(
      context: context,
      barrierColor: barrierColor ?? Colors.black.withOpacity(0.5),
      transitionBuilder: (ctx, a1, a2, child) {
        var curve = Curves.easeInOut.transform(a1.value);
        return Transform.scale(
          scale: curve,
          child: OurDialog(
            description: description,
            icon: icon,
            title: title,
            color: color,
            firstButtonText: buttonText,
            firstButtonFunc: buttonFunc,
            secondButtonText: secondButtonText,
            secoundButtonFunc: secondButtonFunc,
            preventBackword: preventBackword,
            padding: padding,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation) {
        return Container();
      },
    );
  }

  static Future<DateTime?> datePickerDialog({
    required BuildContext context,
    DateTime? selectedDate,
    DateTime? initDate,
    DateTime? minDate,
    DateTime? maxDate,
  }) async {
    return await showDatePickerDialog(
      context: context,
      currentDate: selectedDate ?? DateTime.now(),
      displayedDate: initDate ?? DateTime.now(),
      minDate: minDate ?? DateTime(1920),
      maxDate: maxDate ?? DateTime(3000, 10, 30),
      width: 300,
      height: 300,
      selectedDate: selectedDate,
      initialPickerType: PickerType.days,
      theme: DatePickerPlusTheme(
        headerTheme: const HeaderTheme(
          centerLeadingDate: true,
          leadingDateTextStyle: TextStyle(fontFamily: 'Robot'),
        ),
        daysPickerTheme: DaysPickerTheme(
          currentDateDecoration: const BoxDecoration(),
          currentDateTextStyle: const TextStyle(fontFamily: 'Robot'),
          disabledCellsDecoration: const BoxDecoration(),
          disabledCellsTextStyle: const TextStyle(
              color: sevenColor,
              fontWeight: FontWeight.w400,
              fontFamily: 'Robot'),
          enabledCellsDecoration: const BoxDecoration(),
          enabledCellsTextStyle: const TextStyle(fontFamily: 'Robot'),
          selectedCellDecoration: const BoxDecoration(
              shape: BoxShape.circle, color: sevenColor),
          selectedCellTextStyle: TextStyle(
              fontFamily: 'Robot',
              fontSize: 14.px,
              fontWeight: FontWeight.bold,
              color: primaryColor),
          daysOfTheWeekTheme: DaysOfTheWeekTheme(
            textStyle: Theme.of(context)
                .textTheme
                .bodyMedium!
                .copyWith(fontSize: 13.px, color: secondaryColor),
          ),
        ),
      ),
    );
  }

  static Future<void> showForceUpdateDialog(BuildContext context) {
    final storeUrl =
        Platform.isIOS ? AppConstants.appStoreUrl : AppConstants.playStoreUrl;
    return generalDialog(
      context,
      preventBackword: true,
      title: 'تحديث مطلوب',
      contentText:
          'يتوفر إصدار جديد من التطبيق. يرجى التحديث للاستمرار في الاستخدام.',
      firstButtonText: 'تحديث الآن',
      icon: SvgPicture.asset(AppAssets.warning),
      firstButtonFunc: () {
        launchUrl(Uri.parse(storeUrl), mode: LaunchMode.externalApplication);
      },
    );
  }

  /// Shown when the backend rejects a request because the account is not
  /// verified yet, offering a direct shortcut to the OTP screen.
  static Future<void> showAccountVerificationRequiredDialog(
    BuildContext context, {
    String? contentText,
    required Function onVerify,
  }) {
    return generalDialog(
      context,
      title: 'تأكيد الحساب',
      contentText: contentText ?? 'حسابك بحاجة لتأكيد',
      icon: SvgPicture.asset(AppAssets.warning),
      firstButtonText: 'تأكيد الحساب',
      firstButtonFunc: () {
        context.pop();
        onVerify();
      },
      secondButtonText: 'إلغاء',
      secondButtonFunc: () => context.pop(),
    );
  }

  static Future<void> showSubscriptionExpirationDialog(BuildContext context,
      {bool fromBackendError=false}) {
    return generalDialog(
      context,
      preventBackword: true,
      title: 'انتهت صلاحية الاشتراك',
      contentText:
          'لقد انتهت صلاحية الاشتراك الخاص بك. يرجى تجديد الاشتراك للاستمرار.',
      firstButtonText: 'تجديد الاشتراك',
      icon: SvgPicture.asset(AppAssets.warning),
      firstButtonFunc: () {
        context.pop();
        fromBackendError
            ? context.go(SubscriptionPlansScreen.routeName)
            : context.goUntil(SubscriptionPlansScreen.routeName);
      },
      secondButtonText: 'متابعة بدون اشتراك',
      secondButtonFunc: () {
        context.pop();
        if (!fromBackendError) {
          context.goUntil(HomeWrapper.routeName);
        }
      },
    );
  }
}
