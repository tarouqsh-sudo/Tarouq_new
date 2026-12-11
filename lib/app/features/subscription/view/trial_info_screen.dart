import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:intl/intl.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/logout_dto.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/subscription/cubit/subscription_cubit.dart';
import 'package:tarouq/app/features/subscription/view/subscription_plans_screen.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import 'package:tarouq/core/database/models/user_model.dart';

class TrialInfoScreen extends StatefulWidget {
  static const String routeName = '/TrialInfoScreen';
  const TrialInfoScreen({super.key});

  @override
  State<TrialInfoScreen> createState() => _TrialInfoScreenState();
}

class _TrialInfoScreenState extends State<TrialInfoScreen> {
  Future<void> _handleLogout() async {
    await AppDialogs.generalDialog(
      context,
      title: "تسجيل الخروج؟",
      contentText: "هل انت متأكد من تسجيل الخروج ؟",
      firstButtonText: "نعم، تسجيل الخروج",
      secondButtonText: "إلغاء",
      firstButtonFunc: () {
        context.read<AppWrapperCubit>().logout(LogoutDto());
      },
    );
  }

  Future<void> _handleFreeTrialSubscription() async {
    const freePlanId = 1;
    await context
        .read<SubscriptionCubit>()
        .initFreeTrialSubscription(freePlanId);
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withAppbar: true,
      actionsAppBar: [
        TextButton(
          onPressed: _handleLogout,
          child: Texts.medium('تغيير الحساب'),
        ),
      ],
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 5.h),
              Center(
                child: Texts.headlineLarge('كيف تعمل النسخة التجريبية المجانية',
                    color: primaryColor),
              ),
              SizedBox(height: 5.h),
              const TrialDurationInfo(),
              SizedBox(height: 2.h),
              Texts.small(
                  "استمتع بتجربة مجانية لمدة 7 أيام مع وصول غير محدود إلى المزايا.",
                  textAlign: TextAlign.right,
                  color: primaryColor),
              Texts.small(
                "بعد انتهاء الفترة التجريبية ستحتاج إلى الاشتراك في إحدى خططنا المدفوعة لمتابعة استخدام التطبيق.",
                color: primaryColor,
                textAlign: TextAlign.right,
              ),
              SizedBox(height: 2.h),
              Center(
                child: TextButton(
                    onPressed: () =>
                        context.go(SubscriptionPlansScreen.routeName),
                    child: Texts.medium('عرض جميع الخطط')),
              ),
              SizedBox(height: 5.h),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // Positioned(
                  //   bottom: 0,
                  //   child: Image.asset(
                  //     AppAssets.trailshape1,
                  //     // fit: BoxFit.fill,
                  //     width: 100.w,
                  //     height: 40.h,
                  //   ),
                  // ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Texts.medium('كيف يمكنني الإلغاء ؟'),
                      Texts.small(
                          '''الأمر سهل: افتح تطبيق طاروق، وانقر فوق"الإعدادات" في أعلى اليمين ثم\n"إلغاء النسخة التجريبية المجانية" أنت الآن في ''',
                          color: primaryColor),
                      SizedBox(height: 2.h),
                      Center(
                        child:
                            BlocListener<SubscriptionCubit, SubscriptionState>(
                          listenWhen: (previous, current) =>
                              previous.subscriptionStatus !=
                                  current.subscriptionStatus ||
                              previous.getpaymentIntentStatus !=
                                  current.getpaymentIntentStatus,
                          listener: (context, state) {
                            state.getpaymentIntentStatus == Status.loading ||
                                    state.subscriptionStatus == Status.loading
                                ? Loader.show()
                                : Loader.dismiss();
                            if (state.subscriptionStatus == Status.failed ||
                                state.getpaymentIntentStatus == Status.failed) {
                              AppDialogs.failedDialog(context,
                                  networkError: state.error);
                            }
                            if (state.subscriptionStatus == Status.loaded) {
                              final user = context
                                  .read<SubscriptionCubit>()
                                  .userBox
                                  .getUser();
                              final sub = user?.currentSubscription;

                              if (sub != null && !sub.isExpired) {
                                final startDate = sub.startDate != null
                                    ? DateFormat('yyyy/MM/dd')
                                        .format(sub.startDate!)
                                    : '-';
                                final endDate = sub.endDate != null
                                    ? DateFormat('yyyy/MM/dd')
                                        .format(sub.endDate!)
                                    : '-';

                                AppDialogs.successDialog(
                                  context,
                                  contentText:
                                      "تفاصيل الاشتراك:\nالباقة: ${sub.name ?? ''}\nتاريخ البداية: $startDate\nتاريخ النهاية: $endDate",
                                  preventBackword: true,
                                  buttonText: 'المتابعة',
                                  buttonFunc: () =>
                                      context.goUntil(HomeWrapper.routeName),
                                );
                              } else {
                                AppDialogs.failedDialog(
                                  context,
                                  contentText:
                                      "لا يوجد اشتراك متاح حاليًا. يرجى المحاولة مرة أخرى.",
                                );
                              }
                            }
                          },
                          child: Card(
                            color: primaryColor,
                            child: GestureDetector(
                              onTap: _handleFreeTrialSubscription,
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 15.w, vertical: 2.h),
                                child: Column(
                                  children: [
                                    Texts.headlineSmall(
                                        "بدء النسخة التجريبية المجانية",
                                        color: whiteColor),
                                    Texts.headlineSmall(
                                        "نقرتان للبدء، من السهل جدًا الإلغاء",
                                        color: Colors.white.withOpacity(0.6))
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

class TrialDurationInfo extends StatelessWidget {
  const TrialDurationInfo({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 26.h,
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
              color: primaryColor, borderRadius: BorderRadius.circular(20)),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Icon(Icons.check, color: whiteColor),
              Icon(Icons.notifications_none_rounded, color: whiteColor),
              Icon(Icons.star_border_outlined, color: whiteColor),
            ],
          ),
        ),
        const Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              TrailListTile(
                  title: 'اليوم',
                  value: 'احصل على وصول فوري وشاهد كيف يمكن أن تغير حياتك.'),
              TrailListTile(
                  title: 'في غضون 5 أيام',
                  value:
                      'سنذكرك عبر رسالة بريد إلكتروني أو إشعار بأن النسخة التجريبية الخاصة بك تنتهي.'),
              TrailListTile(
                  title: 'في غضون 7 أيام',
                  value:
                      'بعد 7 أيام من بدء التجربة، ستحتاج إلى الاشتراك في إحدى باقاتنا للاستمرار في استخدام التطبيق.')
            ],
          ),
        )
      ],
    );
  }
}

class TrailListTile extends StatelessWidget {
  final String title;
  final String value;
  const TrailListTile({
    super.key,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minVerticalPadding: 6,
      title: Texts.headlineMedium(title, color: primaryColor),
      subtitle: Texts.xSmall(value, color: secondaryColor),
    );
  }
}
