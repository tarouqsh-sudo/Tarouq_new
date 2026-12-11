part of 'subscription_cubit.dart';

class SubscriptionState extends Equatable {
  final Status status;
  final List<SubscriptionPlansModel> plans;
  final CustomDioException? error;
  final Status subscriptionStatus;
  final Status getpaymentIntentStatus;
  final Status cancelStatus;

  const SubscriptionState({
    this.status = Status.initial,
    this.plans = const [],
    this.error,
    this.subscriptionStatus = Status.initial,
    this.getpaymentIntentStatus = Status.initial,
    this.cancelStatus = Status.initial,
  });

  SubscriptionState copyWith({
    Status? status,
    List<SubscriptionPlansModel>? plans,
    CustomDioException? error,
    Status? subscriptionStatus,
    Status? getpaymentIntentStatus,
    Status? cancelStatus,
  }) =>
      SubscriptionState(
        status: status ?? this.status,
        plans: plans ?? this.plans,
        error: error ?? this.error,
        subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
        getpaymentIntentStatus:
            getpaymentIntentStatus ?? this.getpaymentIntentStatus,
        cancelStatus: cancelStatus ?? this.cancelStatus,
      );

  @override
  List<Object?> get props =>
      [status, plans, error, subscriptionStatus, getpaymentIntentStatus, cancelStatus];
}
