import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/subscription/model/subscription_plans.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

class SubscriptionPlanCard extends StatelessWidget {
  final SubscriptionPlansModel plan;
  final bool isSelected;
  final VoidCallback onTap;

  const SubscriptionPlanCard({
    super.key,
    required this.plan,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          height: 25.h,
          width: 70.w,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: isSelected ? primaryColor : primaryGrayColor,
                  width: 2)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  subtitle: Texts.headlineLarge(plan.name!),
                  trailing: const Icon(Icons.check),
                ),
                const Spacer(),
                Texts.headlineSmall(plan.cost!.toString())
              ],
            ),
          ),
        ),
      ),
    );
  }
}
