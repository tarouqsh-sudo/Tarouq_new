import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/local/section_title.dart';
import 'package:tarouq/app/features/gifts/local/earnings_card.dart';
import 'package:tarouq/app/features/gifts/local/earnings_list_tile.dart';
import 'package:tarouq/app/features/gifts/local/payment_card.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';

class GiftsScreen extends StatefulWidget {
  static const String routeName = '/GiftsScreen';
  const GiftsScreen({super.key});

  @override
  State<GiftsScreen> createState() => _GiftsScreenState();
}

class _GiftsScreenState extends State<GiftsScreen> {
  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withAppbar: true,
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 3.w),
          child: Column(
            children: [
              SizedBox(height: 3.h),
              const EarningsCards(),
              SizedBox(
                width: 100.w,
                child: const SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [PaymentCard(), PaymentCard()]),
                ),
              ),
              const SectionTitle(title: ''),
              ListView.builder(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: 10,
                itemBuilder: (context, index) {
                  return const EarningsListTile();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
