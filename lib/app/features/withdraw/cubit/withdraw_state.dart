part of 'withdraw_cubit.dart';

class WithdrawState extends Equatable {
  final Status getMethodsStatus;
  final Status requestWithdrawStatus;
  final WithdrawModel? withdrawModel;
  final Status historyStatus;
  final List<WithdrawRequestModel> history;
  final CustomDioException? error;

  const WithdrawState({
    this.getMethodsStatus = Status.initial,
    this.requestWithdrawStatus = Status.initial,
    this.withdrawModel,
    this.historyStatus = Status.initial,
    this.history = const [],
    this.error,
  });

  WithdrawState copyWith({
    Status? getMethodsStatus,
    Status? requestWithdrawStatus,
    WithdrawModel? withdrawModel,
    Status? historyStatus,
    List<WithdrawRequestModel>? history,
    CustomDioException? error,
  }) {
    return WithdrawState(
      getMethodsStatus: getMethodsStatus ?? this.getMethodsStatus,
      requestWithdrawStatus:
          requestWithdrawStatus ?? this.requestWithdrawStatus,
      withdrawModel: withdrawModel ?? this.withdrawModel,
      historyStatus: historyStatus ?? this.historyStatus,
      history: history ?? this.history,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        getMethodsStatus,
        requestWithdrawStatus,
        withdrawModel,
        historyStatus,
        history,
        error
      ];
}
