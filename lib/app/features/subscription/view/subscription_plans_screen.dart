import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:intl/intl.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/home/view/home_wrapper.dart';
import 'package:tarouq/app/features/subscription/cubit/subscription_cubit.dart';
import 'package:tarouq/app/features/subscription/local/subscription_plan_card.dart';
import 'package:tarouq/app/features/subscription/local/subscription_plan_card_2.dart';
import 'package:tarouq/app/features/subscription/model/subscription_plans.dart';
import 'package:tarouq/app/features/subscription/view/trial_info_screen.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/launch_util.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';

class SubscriptionPlansScreen extends StatefulWidget {
  static const String routeName = '/SubscriptionPlansScreen';
  const SubscriptionPlansScreen({super.key});

  @override
  State<SubscriptionPlansScreen> createState() =>
      _SubscriptionPlansScreenState();
}

class _SubscriptionPlansScreenState extends State<SubscriptionPlansScreen> {
  int? selectedPlan;

  @override
  void initState() {
    super.initState();
    context.read<SubscriptionCubit>().fetchPlans();
  }

  Future<PaymentMethodModel?> _showPaymentMethodsDialog(
      List<PaymentMethodModel> methods) {
    return showDialog<PaymentMethodModel>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Texts.headlineSmall('اختر طريقة الدفع'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: methods.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final method = methods[index];
                return ListTile(
                  leading: method.imageUrl.isNotEmpty
                      ? Image.network(method.imageUrl, width: 32, height: 32)
                      : null,
                  title: Text(method.paymentMethodAr),
                  subtitle: Text(method.paymentMethodEn),
                  onTap: () => Navigator.of(context).pop(method),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _showCheckSubscriptionDialog() async {
    final cubit = context.read<SubscriptionCubit>();
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Texts.headlineSmall('إتمام عملية الدفع'),
          content: Texts.small(
              'قمنا بفتح صفحة الدفع لك. إذا انتهيت من الدفع اضغط على "التحقق من الاشتراك"، وإذا لم تكمل الدفع اضغط إلغاء.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('التحقق من الاشتراك'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      cubit.checkSubscription();
    }
  }

  Future<void> _handleSubscription() async {
    if (selectedPlan == null) return;

    final cubit = context.read<SubscriptionCubit>();
    final plan = cubit.state.plans[selectedPlan!];

    try {
      final initResult = await cubit.initSubscription(plan.id!);
      if (initResult == null || initResult.paymentMethods.isEmpty) {
        return;
      }

      final selectedMethod =
          await _showPaymentMethodsDialog(initResult.paymentMethods);
      if (selectedMethod == null) return;

      final paymentUrl = await cubit.executeSubscriptionPayment(
          paymentMethodId: selectedMethod.paymentMethodId,
          userSubscriptionId: initResult.userSubscriptionId);
      if (paymentUrl == null) return;

      await launchURL(paymentUrl);
      await _showCheckSubscriptionDialog();
    } catch (e) {
      log(e.toString());
      AppDialogs.failedDialog(context, contentText: e.toString());
    }
  }

  Future<void> _handleCancelCurrentSubscription() async {
    final updatedUser =
        await context.read<SubscriptionCubit>().cancelSubscription();
    if (updatedUser != null) {
      context.read<ProfileCubit>().updateCachedUser(updatedUser);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withAppbar: true,
      body: BlocListener<SubscriptionCubit, SubscriptionState>(
        listener: (context, state) {
          state.getpaymentIntentStatus == Status.loading ||
                  state.subscriptionStatus == Status.loading ||
                  state.cancelStatus == Status.loading
              ? Loader.show()
              : Loader.dismiss();
        },
        child: BlocConsumer<SubscriptionCubit, SubscriptionState>(
          listenWhen: (previous, current) =>
              previous.subscriptionStatus != current.subscriptionStatus ||
              previous.cancelStatus != current.cancelStatus,
          listener: (context, state) {
            if (state.subscriptionStatus == Status.failed ||
                state.getpaymentIntentStatus == Status.failed ||
                state.cancelStatus == Status.failed) {
              AppDialogs.failedDialog(context, networkError: state.error);
            }

            if (state.subscriptionStatus == Status.loaded) {
              log("hiiii");
              final user = context.read<SubscriptionCubit>().userBox.getUser();
              final sub = user?.currentSubscription;

              if (sub != null && !sub.isExpired) {
                final startDate = sub.startDate != null
                    ? DateFormat('yyyy/MM/dd').format(sub.startDate!)
                    : '-';
                final endDate = sub.endDate != null
                    ? DateFormat('yyyy/MM/dd').format(sub.endDate!)
                    : '-';

                AppDialogs.successDialog(
                  context,
                  contentText:
                      "تفاصيل الاشتراك:\nالباقة: ${sub.name ?? ''}\nتاريخ البداية: $startDate\nتاريخ النهاية: $endDate",
                  preventBackword: true,
                  buttonText: 'المتابعة',
                  buttonFunc: () => context.goUntil(HomeWrapper.routeName),
                );
              } else {
                AppDialogs.failedDialog(
                  context,
                  contentText:
                      "لا يوجد اشتراك متاح حاليًا. يرجى المحاولة مرة أخرى.",
                );
              }
            }

            if (state.cancelStatus == Status.loaded) {
              AppDialogs.successDialog(
                context,
                contentText: "تم إلغاء الاشتراك بنجاح",
                buttonText: "حسناً",
                buttonFunc: () => context.pop(),
              );
            }
          },
          builder: (context, state) {
            if (state.status == Status.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == Status.failed) {
              return Center(
                child: TryAgain(
                    error: state.error,
                    onPressed: () =>
                        context.read<SubscriptionCubit>().fetchPlans()),
              );
            }

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.w),
                      child: Texts.headlineLarge(
                          "جوائز غير محدودة . ارجع وحاول مرة أخرى !",
                          color: primaryColor),
                    ),
                    SizedBox(height: 5.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.w),
                      child: Texts.headlineSmall('اختر خطة الدفع'),
                    ),
                    SizedBox(
                      height: 25.h,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        shrinkWrap: true,
                        itemCount: state.plans.length,
                        itemBuilder: (context, index) {
                          final plan = state.plans[index];
                          return SubscriptionPlanCard(
                            plan: plan,
                            isSelected: selectedPlan == index,
                            onTap: () => setState(() => selectedPlan = index),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 2.h),
                    const SubscriptionPlanCard2(),
                    Builder(
                      builder: (context) {
                        final user =
                            context.read<SubscriptionCubit>().userBox.getUser();
                        final sub = user?.currentSubscription;
                        final hasActiveSubscription =
                            sub != null && !sub.isExpired;

                        if (!hasActiveSubscription) {
                          return const SizedBox.shrink();
                        }

                        return Center(
                          child: TextButton(
                            onPressed: _handleCancelCurrentSubscription,
                            child: Texts.medium('إلغاء الاشتراك الحالي'),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 1.h),
                    Texts.xSmall(
                        'بالضغط على "متابعة"، سيتم تحصيل رسوم منك، وسيتم تجديد اشتراكك تلقائيًا بنفس السعر ومدة الباقة حتى تقوم بإلغاء الاشتراك عبر إعدادات متجر التطبيقات، وتوافق على شروطنا.',
                        style: Ts.bodySmall
                            .copyWith(fontSize: 10, color: primaryColor)),
                    SizedBox(height: 2.h),
                    Center(
                      child: Button(
                        text: selectedPlan != null
                            ? "متابعة-${state.plans[selectedPlan!].cost}"
                            : "متابعة",
                        onPressed:
                            selectedPlan == null ? null : _handleSubscription,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
