import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/withdraw/model/request_withdraw_dto.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_model.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_request_model.dart';
import 'package:tarouq/app/features/withdraw/repo/withdraw_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';

part 'withdraw_state.dart';

class WithdrawCubit extends Cubit<WithdrawState> {
  final WithdrawRepo repo;
  WithdrawCubit(this.repo) : super(const WithdrawState());

  Future<void> getWithdrawMethods() async {
    emit(state.copyWith(getMethodsStatus: Status.loading));
    try {
      final res = await repo.getWithdrawMethods();
      emit(state.copyWith(getMethodsStatus: Status.loaded, withdrawModel: res));
    } on CustomDioException catch (e) {
      emit(state.copyWith(getMethodsStatus: Status.failed, error: e));
    } catch (e) {
      emit(state.copyWith(getMethodsStatus: Status.failed));
    }
  }

  Future<void> requestWithdraw(RequestWithdrawDto dto) async {
    emit(state.copyWith(requestWithdrawStatus: Status.loading));
    print('object');
    try {
      await repo.requestWithdraw(dto);
      emit(state.copyWith(requestWithdrawStatus: Status.loaded));
    } on CustomDioException catch (e) {
      emit(state.copyWith(requestWithdrawStatus: Status.failed, error: e));
    } catch (e) {
      print(e.toString());
      emit(state.copyWith(requestWithdrawStatus: Status.failed));
    }
  }

  Future<void> getMyWithdrawals() async {
    emit(state.copyWith(historyStatus: Status.loading));
    try {
      final history = await repo.getMyWithdrawals();
      emit(state.copyWith(historyStatus: Status.loaded, history: history));
    } on CustomDioException catch (e) {
      emit(state.copyWith(historyStatus: Status.failed, error: e));
    } catch (e) {
      emit(state.copyWith(historyStatus: Status.failed));
    }
  }
}
