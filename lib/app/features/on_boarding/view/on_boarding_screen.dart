import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/on_boarding/cubit/on_boarding_cubit.dart';
import 'package:tarouq/app/features/on_boarding/view/widget/on_boarding_item_widget.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_constants.dart';

class OnBoardingScreen extends StatefulWidget {
  static const String routeName = '/OnBoardingScreen';

  const OnBoardingScreen({super.key});

  @override
  State<OnBoardingScreen> createState() => _OnBoardingScreenState();
}

class _OnBoardingScreenState extends State<OnBoardingScreen> {
  PageController pageController = PageController(initialPage: 0);

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      backgroundColor: primaryColor,
      body: Stack(
        children: [
          PageView.builder(
            physics: const NeverScrollableScrollPhysics(),
            controller: pageController,
            onPageChanged: (int page) {
              BlocProvider.of<OnBoardingCubit>(context, listen: false)
                  .changePageOnBoarding(page);
            },
            itemCount: AppConstants.onBoardingList.length,
            itemBuilder: (context, index) {
              return OnBoardingItemWidget(
                onBoardingItemModel: AppConstants.onBoardingList[index],
              );
            },
          ),
          Positioned(
            top: 7.h,
            left: 0,
            right: 0,
            child: Image.asset(
              AppAssets.appLogo,
              width: 75,
              height: 55,
            ),
          ),
          Positioned(
            bottom: 7.h,
            left: 0,
            right: 0,
            child: BlocBuilder<OnBoardingCubit, OnBoardingState>(
              builder: (context, state) {
                int currentPage = 0;
                if (state is ChangePageState) {
                  currentPage = state.page;
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Button(
                      text: currentPage !=
                              (AppConstants.onBoardingList.length - 1)
                          ? 'التالي'
                          : 'ابدأ التجربة',
                      onPressed: () {
                        if (currentPage !=
                            (AppConstants.onBoardingList.length - 1)) {
                          currentPage = currentPage + 1;
                          pageController.animateToPage(currentPage,
                              curve: Curves.easeInOut,
                              duration: const Duration(milliseconds: 700));
                        } else {
                          context.go(AuthRedirectScreen.routeName,
                              replacement: true);
                        }
                      },
                      buttonColor: currentPage !=
                              (AppConstants.onBoardingList.length - 1)
                          ? primaryColor
                          : thirdColor,
                      buttonHight: 6.h,
                      textColor: currentPage !=
                              (AppConstants.onBoardingList.length - 1)
                          ? whiteColor
                          : primaryColor,
                    ),
                    SizedBox(
                      height: 2.h,
                    ),
                    if (currentPage != (AppConstants.onBoardingList.length - 1))
                      Button(
                        text: 'تخطي',
                        onPressed: () {
                          context.go(AuthRedirectScreen.routeName,
                              replacement: true);
                        },
                        textColor: blackColor,
                        buttonColor: const Color.fromRGBO(227, 236, 235, 1),
                        borderColor: blackColor,
                        boarderWidth: 1,
                        buttonHight: 6.h,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
