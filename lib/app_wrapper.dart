import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';

import 'app/features/app_configuration/cubits/config_cubit.dart';
import 'app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'app/features/splash/view/splash_screen.dart';

class AppWrapper extends StatefulWidget {
  const AppWrapper({super.key});

  @override
  AppWrapperState createState() => AppWrapperState();
}

class AppWrapperState extends State<AppWrapper> {
  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      //statusBarColor: Colors.transparent, // edge-to-edge
      //systemNavigationBarColor: Colors.transparent, // transparent navbar
      //systemNavigationBarDividerColor: Colors.transparent,
      //statusBarIconBrightness: Brightness.dark,
      //systemNavigationBarIconBrightness: Brightness.dark,
      //statusBarBrightness: Brightness.light,
    )); // Transparent system bars for edge-to-edge <mcreference link="https://github.com/flutter/flutter/issues/34678" index="0">0</mcreference>
    //SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge); // Draw behind system bars <mcreference link="https://github.com/flutter/flutter/issues/34678" index="0">0</mcreference>

    return BlocBuilder<AppWrapperCubit, AppWrapperCubitState>(
      // While a logout or account deletion runs, and when it fails, the user
      // is still logged in: keep the home page. The splash shown here before
      // sent them to onboarding after its 2 s timer. Coming back to logged
      // in after a failure doesn't rebuild either: the subscription check
      // below would navigate again.
      buildWhen: (previous, current) => switch (current.userState) {
        UserState.userLoggingOutLoading || UserState.userLoggingOutFailed =>
          false,
        UserState.userAuthenticated =>
          previous.userState != UserState.userLoggingOutFailed,
        _ => true,
      },
      builder: (context, state) {
        switch (state.userState) {
          case UserState.initial:
            return const SplashScreen();
          case UserState.userAuthLoading:
            return const SplashScreen();
          case UserState.userUnauthenticated:
            return const SplashScreen();
          case UserState.userLoggingOutSuccess:
            return const AuthRedirectScreen();
          case UserState.userAuthenticated:
            // Check subscription when user is authenticated
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final user = context.read<ProfileCubit>().getCachedUser();
              if (user != null) {
                context.handlePoetSubscriptionOnAppWrapper(user);
              }
            });
            return const HomeWrapper();
          default:
            return const SplashScreen();
        }
      },
    );
  }
}
