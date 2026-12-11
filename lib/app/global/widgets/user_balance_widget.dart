import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';

import '../../../core/styles/style.dart';
import 'row_balance_widget.dart';

class UserBalanceWidget extends StatelessWidget {
  const UserBalanceWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConfigCubit, ConfigState>(builder: (context, state) {
      switch (state.configStatus) {
        case Status.loading:
          return const Center(child: LoadingWidget());
        case Status.failed:
          return TryAgain(
              error: state.configError,
              onPressed: () => context.read<ConfigCubit>().fetchConfig());
        case Status.loaded:
          return Column(
            children: [
              RowBalanceWidget(
                  title: 'عدد الجواهر',
                  isMoney: false,
                  amount: state.config!.userDiamonds.toString()),
              SizedBox(height: 2.h),
              RowBalanceWidget(
                  title: 'رصيدك الحالي',
                  isMoney: true,
                  amount: (state.config!.userDiamonds! *
                          int.parse(state.config!.diamondPrice!.value))
                      .toString()),
              SizedBox(height: 1.5.h),
              const Divider(color: sevenColor)
            ],
          );
        case Status.initial:
          return const SizedBox.shrink();
      }
    });
  }
}
