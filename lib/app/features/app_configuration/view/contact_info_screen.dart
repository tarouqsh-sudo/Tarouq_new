import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';

import '../../../../core/styles/style.dart';
import '../../../../core/utils/app_assets.dart';
import '../../../../core/utils/launch_util.dart';
import '../../../global/widgets/custom_scaffold.dart';
import '../../../global/widgets/texts.dart';
import '../local/contact_us_card_widget.dart';
import '../local/row_contact_us_widget.dart';

class ContactInfoScreen extends StatelessWidget {
  static const String routeName = '/ContactInfoScreen';

  const ContactInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withAppbar: true,
      withNavBar: true,
      titleAppbar: 'معلومات الاتصال',
      actionsAppBar: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          child: Image.asset(AppAssets.appLogo),
        )
      ],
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
              final phone = config?.contactUsPhone ?? '';
              final email = config?.contactUsEmail ?? '';
              final whatsapp = config?.contactUsWhatsappNumber ?? '';
              final website = config?.contactUsWebsite ?? '';
              // The admin's social links, in this order; one without a
              // link has no icon. TikTok's mark is an SVG, shown with its
              // own colours.
              final socials = <(Widget, String)>[
                (
                  Image.asset(AppAssets.facebookLogo, width: 29, height: 29),
                  config?.contactUsFacebook ?? ''
                ),
                (
                  Image.asset(AppAssets.instagramLogo, width: 29, height: 29),
                  config?.contactUsInstagram ?? ''
                ),
                (
                  SvgPicture.asset(AppAssets.tiktokLogo, width: 29, height: 29),
                  config?.contactUsTiktok ?? ''
                ),
                (
                  Image.asset(AppAssets.snapchatLogo, width: 29, height: 29),
                  config?.contactUsSnapchat ?? ''
                ),
              ].where((s) => s.$2.trim().isNotEmpty).toList();

              return SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: 9.h,
                ),
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 7.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 4.h),
                        child: Container(
                          height: 1,
                          width: double.infinity,
                          color: sevenColor,
                        ),
                      ),
                      Texts.headlineLarge('مرحبا بك..!', color: secondaryColor),
                      SizedBox(
                        height: 1.h,
                      ),
                      Texts.headlineLarge('كيف يمكننا مساعدتك؟',
                          style:
                              TextStyle(fontSize: 30.px, color: primaryColor)),
                      SizedBox(
                        height: 2.h,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: ContactUsCardWidget(
                              icon: AppAssets.phoneIcon,
                              title: 'اتصل بنا',
                              onTap: () {
                                launchCallPhoneNumber(phone);
                              },
                            ),
                          ),
                          SizedBox(
                            width: 3.w,
                          ),
                          Expanded(
                            child: ContactUsCardWidget(
                              icon: AppAssets.emailIcon,
                              title: 'بريد إلكتروني',
                              onTap: () {
                                launchEmail(email);
                              },
                            ),
                          ),
                          SizedBox(
                            width: 3.w,
                          ),
                          Expanded(
                            child: ContactUsCardWidget(
                              icon: AppAssets.whatsappIcon,
                              widthIcon: 30,
                              heightIcon: 30,
                              title: 'واتساب',
                              onTap: () {
                                launchWhatsapp(whatsapp);
                              },
                            ),
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 3.h,
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: Theme.of(context).cardColor,
                            boxShadow: const [
                              BoxShadow(
                                offset: Offset(0, 4),
                                blurRadius: 16,
                                spreadRadius: 0,
                                color: Color.fromRGBO(0, 0, 0, 0.08),
                              )
                            ]),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(children: [
                                TextSpan(
                                    text: 'تطبيق طاروق ',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineLarge!
                                        .copyWith(
                                            color: primaryColor,
                                            fontSize: 26.px)),
                                TextSpan(
                                  text: '(للمحاورات الشعرية)',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium!
                                      .copyWith(
                                        color: sevenColor,
                                      ),
                                )
                              ]),
                            ),
                            SizedBox(
                              height: 1.h,
                            ),
                            Text(
                              "تطبيق أدبي يستضيف اهم الشعراء السعوديين والعرب من كافة انحاء البلاد. تمكنك المشاركة من اكتساب معرفة كبيرة بالشعر والشعراء ذوي الخبرة الرائعة بالشعر والأدب",
                              style: Ts.bodyMedium.copyWith(fontSize: 16.px),
                            ),
                            SizedBox(
                              height: 2.h,
                            ),
                            // Only what the admin set; numbers and links
                            // read left to right (RowContactUsWidget).
                            if (phone.trim().isNotEmpty)
                              RowContactUsWidget(
                                  icon: AppAssets.phoneIcon,
                                  text: phone,
                                  onTap: () => launchCallPhoneNumber(phone)),
                            if (whatsapp.trim().isNotEmpty)
                              RowContactUsWidget(
                                  icon: AppAssets.whatsappIcon,
                                  text: whatsapp,
                                  onTap: () => launchWhatsapp(whatsapp)),
                            if (website.trim().isNotEmpty)
                              // earth_icon.svg is a picture inside an SVG,
                              // which flutter_svg doesn't draw.
                              RowContactUsWidget(
                                  iconData: Icons.language_rounded,
                                  text: website,
                                  onTap: () => launchURL(website)),
                            // Hidden when the admin set none of them.
                            if (socials.isNotEmpty) ...[
                              SizedBox(
                                height: 3.h,
                              ),
                              Container(
                                height: 1,
                                width: double.infinity,
                                color: Colors.black.withOpacity(0.06),
                              ),
                              SizedBox(
                                height: 2.h,
                              ),
                              Row(
                                children: [
                                  const Spacer(),
                                  for (var i = 0; i < socials.length; i++)
                                    Padding(
                                      padding: EdgeInsetsDirectional.only(
                                          start: i == 0 ? 0 : 15),
                                      child: GestureDetector(
                                        onTap: () => launchURL(socials[i].$2),
                                        child: socials[i].$1,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 10.h),
                    ],
                  ),
                ),
              );
          }
        },
      ),
    );
  }
}
