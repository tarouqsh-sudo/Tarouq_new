import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/features/gifts/cubit/gifts_cubit.dart';
import 'package:tarouq/app/features/gifts/local/received_gift_item_widget.dart';
import 'package:tarouq/app/features/gifts/model/user_gifts_model.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/user_balance_widget.dart';
import 'package:tarouq/core/styles/style.dart';

class MyGiftsReceivedScreen extends StatefulWidget {
  static const String routeName = '/MyGiftsReceivedScreen';
  const MyGiftsReceivedScreen({super.key});

  @override
  State<MyGiftsReceivedScreen> createState() => _MyGiftsReceivedScreenState();
}

class _MyGiftsReceivedScreenState extends State<MyGiftsReceivedScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ConfigCubit>().fetchConfig();
    context.read<GiftsCubit>().fetchReceivedGifts(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withNavBar: true,
      withAppbar: true,
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 2.h),
            const UserBalanceWidget(),
            Texts.headlineLarge(
              'قائمة الهدايا',
              style: Ts.headlineLarge.copyWith(
                color: primaryColor,
                fontSize: 26.px,
              ),
            ),
            SizedBox(height: 2.h),
            Expanded(
              child: FadeInUp(
                child: BlocBuilder<GiftsCubit, GiftsState>(
                  builder: (context, state) {
                    return PaginatedList<RecievedGiftInfo>(
                      physics: AlwaysScrollableScrollPhysics(),
                      withRefresh: true,
                      shrinkWrap: true,
                      state: state,
                      loadingWidget: ShimmerWidget(type: ShimmerType.verticalList,width: 100.w,height: 10.h),
                      onFetch: ({bool refresh = false}) => context
                          .read<GiftsCubit>()
                          .fetchReceivedGifts(refresh: true),
                      itemBuilder: (context, gift, index) =>
                          ReceivedGiftItemWidget(gift: gift),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
