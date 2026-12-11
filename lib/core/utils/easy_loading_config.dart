import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:loader_overlay/loader_overlay.dart';

import '../../app/global/widgets/loading_widget.dart';
import '../../main.dart';
import '../styles/style.dart';

class EasyLoadingConfig {
  static const loadingText = "Loading";
  static void config() {
    EasyLoading.instance
      ..radius = 10.0
      ..contentPadding = EdgeInsets.zero
      ..maskColor = Colors.black.withOpacity(0.5)
      ..progressColor = Colors.white
      ..indicatorColor = Colors.white
      ..loadingStyle = EasyLoadingStyle.dark
      ..userInteractions = false
      ..indicatorWidget = const LoadingWidget()
      // ..maskType = EasyLoadingMaskType.none
      ..dismissOnTap = false
      // ..backgroundColor = Colors.black.withOpacity(0.5)
      // ..contentPadding = EdgeInsets.zero
      ..textPadding = EdgeInsets.zero
      ..textColor = primaryColor;
  }
}
  
class Loader {
  static void show({String? status}) {
    // Intercept the back button
    BackButtonInterceptor.add(interceptor);

    // Show the loader
    MyApp.navigatorKey.currentState!.context.loaderOverlay.show();

    // EasyLoading.show(status: status);
  }

  static void dismiss() {
    // Dismiss the loader
    MyApp.navigatorKey.currentState!.context.loaderOverlay.hide();

    // EasyLoading.dismiss();

    // Dismiss the back button interceptor
    BackButtonInterceptor.remove(interceptor);
  }

  // Back button interceptor function
  static bool interceptor(bool stopEvent, RouteInfo info) {
    // Do whatever you want when intercepting the back button
    return true;
  }
}
