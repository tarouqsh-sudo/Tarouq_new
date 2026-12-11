import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';

import '../../../../core/styles/style.dart';
import '../../../global/widgets/custom_scaffold.dart';
import '../../../global/widgets/texts.dart';

class ConfigurationScreen extends StatelessWidget {
  static const String routeName = '/ConfigurationScreen';
  final String titleScreen;
  final bool isTermsOfUse;
  final bool isPrivacyPolicy;
  final bool isAboutUs;

  const ConfigurationScreen({
    super.key,
    required this.titleScreen,
    this.isTermsOfUse = false,
    this.isPrivacyPolicy = false,
    this.isAboutUs = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withAppbar: true,
      withNavBar: true,
      body: BlocBuilder<ConfigCubit, ConfigState>(
        builder: (context, state) {
          switch (state.configStatus) {
            case Status.initial:
              context.read<ConfigCubit>().fetchConfig();
              return const Center(child: LoadingWidget());
            case Status.loading:
              return const Center(child: LoadingWidget());
            case Status.failed:
              return TryAgain(
                  error: state.configError,
                  onPressed: () => context.read<ConfigCubit>().fetchConfig());
            case Status.loaded:
              final config = state.config;
              String htmlText = '';
              if (config != null) {
                if (isPrivacyPolicy) {
                  htmlText = config.privacyPolicy ?? '';
                } else if (isAboutUs) {
                  htmlText = config.aboutUs ?? '';
                } else if (isTermsOfUse) {
                  htmlText = config.termsOfUse ?? '';
                }
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    height: 2.h,
                  ),
                  Texts.headlineLarge(
                    titleScreen,
                    color: primaryColor,
                  ),
                  SizedBox(
                    height: 3.h,
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 7.w),
                    child: Container(
                      height: 1,
                      width: double.infinity,
                      color: sevenColor,
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: EdgeInsets.all(2.w),
                        child: HtmlWidget(
                          htmlText,
                          renderMode: RenderMode.column,
                          textStyle: TextStyle(fontSize: 16.sp),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],
              );
          }
        },
      ),
    );
  }
}
