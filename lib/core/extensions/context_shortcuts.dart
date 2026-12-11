// ignore_for_file: camel_case_extensions

import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:colorize/colorize.dart';
import 'package:flutter/services.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/subscription/view/subscription_plans_screen.dart';
import 'package:tarouq/app/features/subscription/view/trial_info_screen.dart';
import 'package:tarouq/core/database/models/user_model.dart';

import '../database/secure/secure_storage.dart';
import '../utils/app_dialogs.dart';

extension contextX on BuildContext {
  TextTheme get t => Theme.of(this)
      .textTheme; //Text('Hello World!', style: context.bodyLarge),

  String? get currentRouteName => ModalRoute.of(this)?.settings.name;

  void showSnackbar(String message) => ScaffoldMessenger.of(this).showSnackBar(
        SnackBar(content: Text(message)),
      ); //context.showSnackbar('Here is your snack!'),

  Future<dynamic> go(String routeName,
      {Object? arguments, bool replacement = false}) {
    printRoute(routeName);
    return !replacement
        ? Navigator.pushNamed(this, routeName, arguments: arguments)
        : Navigator.pushReplacementNamed(this, routeName, arguments: arguments);
  } //   context.navigateTo('/second');

  Future<void> goUntil(String routeName, {Object? arguments}) {
    printRoute(routeName);
    return Navigator.pushNamedAndRemoveUntil(this, routeName, (route) => false,
        arguments: arguments);
  }

  void pop({dynamic value}) {
    return Navigator.pop(this, value);
  }

  void popUntil(String routeName,
      {Function? onComplete, bool checkRoot = false}) {
    Navigator.of(this, rootNavigator: false).popUntil((route) {
      if (checkRoot
          ? (route.settings.name == routeName || route.settings.name == '/')
          : route.settings.name == routeName) {
        if (onComplete != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onComplete();
          });
        }
        return true;
      }
      return false;
    });
  }

  bool canPop() {
    return Navigator.canPop(this);
  }

  Future<bool?> isGuestUser({bool replacement = false}) async {
    if (!await SecureStorage().hasAccessToken()) {
      // ignore: use_build_context_synchronously
      return await AppDialogs.generalDialog(
            this,
            preventBackword: false,
            title: "تسجيل الدخول مطلوب",
            firstButtonText: "تسجيل الدخول",
            secondButtonText: "الغاء",
            firstButtonFunc: () =>
                go(AuthRedirectScreen.routeName, replacement: replacement),
            secondButtonFunc: () => pop(value: true),
            contentText: "يرجى تسجيل الدخول للوصول إلى جميع ميزات التطبيق",
          ) ??
          true;
    }
    return null;
  }

  void handlePoetSubscription(UserModel user) {
    if (user.isAppleReviewAccount) {
      goUntil(HomeWrapper.routeName);
      return;
    }
    if (!user.needsSubscription) {
      goUntil(HomeWrapper.routeName);
    } else if (user.subscriptions == null || user.subscriptions!.isEmpty) {
      goUntil(TrialInfoScreen.routeName);
    } else {
      AppDialogs.showSubscriptionExpirationDialog(this);
    }
  }

  void handlePoetSubscriptionOnAppWrapper(UserModel user) {
    if (user.isAppleReviewAccount) {
      goUntil(HomeWrapper.routeName);
      return;
    }
    if (!user.needsSubscription) {
    } else if (user.subscriptions == null || user.subscriptions!.isEmpty) {
      goUntil(TrialInfoScreen.routeName);
    } else {
      // AppDialogs.showSubscriptionExpirationDialog(this);
    }
  }
}

extension StringCasingExtension on String {
  String get toCapitalized =>
      length > 0 ? '${this[0].toUpperCase()}${substring(1).toLowerCase()}' : '';

  String get toTitleCase => replaceAll(RegExp(' +'), ' ')
      .split(' ')
      .map((str) => str.toCapitalized)
      .join(' ');

  String get toCompetitionType =>
      this == 'private' ? 'المجموعة الخاصة' : 'المجموعة العامة';
}

extension DeviceUtils on BuildContext {
  bool get isSmallScreen {
    final mediaQuery = MediaQuery.of(this);
    return mediaQuery.size.longestSide < 680;
  }

  bool get isLargeScreen {
    final mediaQuery = MediaQuery.of(this);
    final size = mediaQuery.size;
    final diagonal = size.longestSide;
    return diagonal >= 900; // Adjust as needed
  }
}

printRoute(String routeName) {
  var route = Colorize(routeName);
  route.apply(Styles.GREEN);
  log("Go to $route");
}

extension Stringx on String? {
  String orEmpty() => (this == null) ? "" : this!;
}

void portraitModeOnly() {
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
}

void enableRotation() {
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}

// Add this extension somewhere appropriate in your codebase
extension NavigatorStateExtension on NavigatorState {
  String? get currentRouteName {
    String? currentPath;
    popUntil((route) {
      currentPath = route.settings.name;
      return true;
    });
    return currentPath;
  }
}
