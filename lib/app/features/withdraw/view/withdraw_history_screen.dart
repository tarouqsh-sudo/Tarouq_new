import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/withdraw/cubit/withdraw_cubit.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_request_model.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/date_util.dart';

/// My withdrawal requests (`POST /withdraw/withdraws`). Diamonds leave the
/// balance only when a request is accepted.
class WithdrawHistoryScreen extends StatefulWidget {
  static const String routeName = '/WithdrawHistoryScreen';

  const WithdrawHistoryScreen({super.key});

  @override
  State<WithdrawHistoryScreen> createState() => _WithdrawHistoryScreenState();
}

class _WithdrawHistoryScreenState extends State<WithdrawHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<WithdrawCubit>().getMyWithdrawals();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withAppbar: true,
      withNavBar: true,
      titleAppbar: 'طلبات السحب',
      body: BlocBuilder<WithdrawCubit, WithdrawState>(
        buildWhen: (a, b) =>
            a.historyStatus != b.historyStatus || a.history != b.history,
        builder: (context, state) {
          switch (state.historyStatus) {
            case Status.initial:
            case Status.loading:
              return const Center(child: LoadingWidget());
            case Status.failed:
              return TryAgain(
                  error: state.error,
                  onPressed: () =>
                      context.read<WithdrawCubit>().getMyWithdrawals());
            case Status.loaded:
              if (state.history.isEmpty) {
                return Center(child: Texts.small('لا توجد طلبات سحب'));
              }
              return RefreshIndicator(
                onRefresh: () =>
                    context.read<WithdrawCubit>().getMyWithdrawals(),
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(5.w, 2.h, 5.w, 10.h),
                  itemCount: state.history.length,
                  separatorBuilder: (_, __) => SizedBox(height: 1.h),
                  itemBuilder: (context, i) =>
                      _WithdrawRow(item: state.history[i]),
                ),
              );
          }
        },
      ),
    );
  }
}

class _WithdrawRow extends StatelessWidget {
  final WithdrawRequestModel item;

  const _WithdrawRow({required this.item});

  (String, Color) get _status {
    switch (item.status.toLowerCase()) {
      case 'accepted':
      case 'approved':
      case 'completed':
        return ('مقبول', Colors.green);
      case 'rejected':
      case 'refused':
        return ('مرفوض', Colors.redAccent);
      default:
        return ('قيد المراجعة', Colors.orange);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = _status;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: primaryColor.withOpacity(.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Texts.medium(
                  item.diamonds != null
                      ? '${item.diamonds} ماسة'
                      : (item.amount ?? '#${item.id}'),
                  color: primaryColor,
                ),
                if (item.methodName != null) Texts.xSmall(item.methodName!),
                if (item.createdAt != null)
                  Texts.xSmall(
                      convertSimpleFormat(item.createdAt!.toLocal()),
                      color: Colors.grey.shade600),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.5.h),
            decoration: BoxDecoration(
              color: color.withOpacity(.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Texts.xSmall(label, color: color),
          ),
        ],
      ),
    );
  }
}
