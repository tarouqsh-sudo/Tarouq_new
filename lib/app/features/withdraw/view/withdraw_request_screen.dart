import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/app_configuration/cubits/config_cubit.dart';
import 'package:tarouq/app/features/app_configuration/models/config_model.dart';
import 'package:tarouq/app/features/withdraw/cubit/withdraw_cubit.dart';
import 'package:tarouq/app/features/withdraw/model/request_withdraw_dto.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/row_balance_widget.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_model.dart';
import 'package:tarouq/app/features/withdraw/sections/input_amount_section.dart';
import 'package:tarouq/app/features/withdraw/view/withdraw_request_detail_screen.dart';
import 'package:tarouq/app/features/withdraw/view/withdraw_history_screen.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import '../sections/select_withdraw_method_section.dart';
import '../../../global/widgets/user_balance_widget.dart';

class WithdrawRequestScreen extends StatefulWidget {
  static const String routeName = '/WithdrawRequestScreen';

  const WithdrawRequestScreen({super.key});

  @override
  State<WithdrawRequestScreen> createState() => _WithdrawRequestScreenState();
}

class _WithdrawRequestScreenState extends State<WithdrawRequestScreen> {
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  WithdrawalMethod? _withdrawalMethod;
  TextEditingController amountCTRL = TextEditingController();
  ConfigModel? _config;

  String? _validateAmount(String? value) {
    if (value == null || value.isEmpty) {
      return 'الرجاء إدخال المبلغ';
    }

    final amount = int.tryParse(value);
    if (amount == null) return 'الرجاء إدخال رقم صحيح';

    if (_config == null) return null;

    final minAmount = int.tryParse(_config?.minimumWithdrawal?.value ?? '0');
    final maxAmount = int.tryParse(_config?.maximumWithdrawal?.value ?? '0');
    final userDiamonds = _config?.userDiamonds ?? 0;

    if (minAmount != null && amount < minAmount) {
      return 'الحد الأدنى للسحب هو $minAmount';
    }
    if (maxAmount != null && amount > maxAmount) {
      return 'الحد الأقصى للسحب هو $maxAmount';
    }
    if (amount != 0 && amount > userDiamonds) {
      return 'هذا المبلغ لا يتوافر في رصيدك';
    }

    return null;
  }

  @override
  void initState() {
    super.initState();
    context.read<WithdrawCubit>().getWithdrawMethods();
    context.read<ConfigCubit>().fetchConfig();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withNavBar: true,
      withAppbar: true,
      body: BlocBuilder<ConfigCubit, ConfigState>(
        builder: (context, state) {
          switch (state.configStatus) {
            case Status.loading:
              return const Center(child: LoadingWidget());
            case Status.failed:
              return TryAgain(
                  error: state.configError,
                  onPressed: () => context.read<ConfigCubit>().fetchConfig());
            case Status.loaded:
              _config ??= state.config;
              return BlocBuilder<WithdrawCubit, WithdrawState>(
                builder: (context, state) {
                  switch (state.getMethodsStatus) {
                    case Status.loading:
                      return const Center(child: LoadingWidget());
                    case Status.failed:
                      return TryAgain(
                          error: state.error,
                          onPressed: () => context
                              .read<WithdrawCubit>()
                              .getWithdrawMethods());
                    default:
                  }
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Form(
                      key: formKey,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(bottom: 9.5.h),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 2.h),
                            const UserBalanceWidget(),
                            SizedBox(height: 1.5.h),
                            RowBalanceWidget(
                                title: 'ادخل المبلغ الذي تريد سحبه',
                                amount: int.parse(_config!.diamondPrice!.value)
                                    .toString(),
                                isPriceOfDiamond: true),
                            SizedBox(height: 1.h),
                            if (_config != null)
                              Texts.small(
                                'الحد الأدنى للسحب: ${_config?.minimumWithdrawal?.value ?? "0"} - الحد الأقصى للسحب: ${_config?.maximumWithdrawal?.value ?? "0"}',
                                color: primaryColor,
                              ),
                            SizedBox(height: 2.h),
                            InputAmountSection(
                                ctrl: amountCTRL, validator: _validateAmount),
                            SizedBox(height: 1.5.h),
                            SelectWithdrawMethodSection(
                              methods:
                                  state.withdrawModel?.withdrawalMethods ?? [],
                              onSelectMethod:
                                  (WithdrawalMethod selectedMethod) {
                                _withdrawalMethod = selectedMethod;
                              },
                            ),
                            SizedBox(height: 3.h),
                            Button(
                                text: 'التالي',
                                onPressed: () {
                                  if (formKey.currentState!.validate() &&
                                      _withdrawalMethod != null) {
                                    final amount =
                                        int.tryParse(amountCTRL.text);
                                    if (amount != null) {
                                      context.go(
                                        WithdrawRequestDetailScreen.routeName,
                                        arguments: RequestWithdrawDto(
                                            amount,
                                            _withdrawalMethod!.id,
                                            _withdrawalMethod!.methodFields),
                                      );
                                    }
                                  } else if (_withdrawalMethod == null) {
                                    AppSnackbars.showSnackBar(
                                        context,
                                        'الرجاء اختيار طريقة السحب',
                                        Colors.red);
                                  }
                                },
                                buttonHight: 6.5.h),
                            SizedBox(height: 1.h),
                            Center(
                              child: TextButton(
                                onPressed: () => context
                                    .go(WithdrawHistoryScreen.routeName),
                                child: Texts.small('طلبات السحب السابقة',
                                    color: primaryColor),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            case Status.initial:
              return LoadingWidget();
            // TODO: Handle this case.
          }
        },
      ),
    );
  }
}
