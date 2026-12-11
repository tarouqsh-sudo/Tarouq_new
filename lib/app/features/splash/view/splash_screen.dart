import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/on_boarding/view/on_boarding_screen.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import '../../../../core/utils/app_assets.dart';

class SplashScreen extends StatefulWidget {
  static const String routeName = '/SplashScreen';

  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool isStartAnimationLogo = false;

  @override
  void initState() {
    Future.delayed(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      setState(() => isStartAnimationLogo = true);
    });
    Future.delayed(const Duration(seconds: 2), _leaveSplash);
    super.initState();
  }

  /// After the logo: onboarding, unless a saved session was found. The
  /// session check can take longer than the 2 s on a slow start (a cold
  /// start, a phone just switched on); going on without it sent a
  /// signed-in user to onboarding, and from there to the sign-in page.
  Future<void> _leaveSplash() async {
    if (!mounted) return;
    final appWrapper = context.read<AppWrapperCubit>();
    await appWrapper.started
        .timeout(const Duration(seconds: 8), onTimeout: () {});
    if (!mounted) return;
    if (appWrapper.state.userState == UserState.userAuthenticated) {
      // Under the app wrapper, home replaces this splash on the next
      // frame. A splash opened as a route of its own goes home itself.
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) context.goUntil(HomeWrapper.routeName);
      return;
    }
    context.goUntil(OnBoardingScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withGradientBackground: true,
      body: Center(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 140,
              height: 168,
              child: Stack(
                children: [
                  AnimatedPositionedDirectional(
                    width: 140,
                    height: 168,
                    start: isStartAnimationLogo ? 0 : -200,
                    duration: const Duration(seconds: 1),
                    child: Image.asset(
                      AppAssets.splashLogoPart1,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 20,
              height: 168,
              child: Stack(
                children: [
                  AnimatedPositionedDirectional(
                    width: 20,
                    height: 168,
                    top: isStartAnimationLogo ? 0 : -200,
                    duration: const Duration(seconds: 1),
                    child: Image.asset(
                      AppAssets.splashLogoPart2,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: 109,
                height: 163,
                child: Stack(
                  children: [
                    AnimatedPositionedDirectional(
                      width: 109,
                      height: 163,
                      end: isStartAnimationLogo ? 0 : -200,
                      duration: const Duration(seconds: 1),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Image.asset(
                            AppAssets.splashLogoPart3,
                          ),
                          PositionedDirectional(
                            bottom: 50,
                            start: 10,
                            width: 98,
                            height: 25,
                            child: Image.asset(
                              AppAssets.splashLogoPart4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
