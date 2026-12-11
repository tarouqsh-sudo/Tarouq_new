part of 'packages_cubit.dart';

class PackageState extends PaginatedState<PackageModel> {
  final Status purchaseStatus;
  final Status getpaymentIntentStatus;
  final Status iapStatus;

  const PackageState({
    super.status = Status.initial,
    super.error,
    super.items = const [],
    super.hasReachedMax = false,
    this.purchaseStatus = Status.initial,
    this.getpaymentIntentStatus = Status.initial,
    this.iapStatus = Status.initial,
  });

  @override
  List<Object?> get props =>
      [...super.props, purchaseStatus, getpaymentIntentStatus, iapStatus];

  @override
  PackageState copyWith({
    Status? status,
    CustomDioException? error,
    List<PackageModel>? items,
    bool? hasReachedMax,
    Status? purchaseStatus,
    Status? getpaymentIntentStatus,
    Status? iapStatus,
  }) =>
      PackageState(
        status: status ?? this.status,
        error: error ?? this.error,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
        purchaseStatus: purchaseStatus ?? this.purchaseStatus,
        getpaymentIntentStatus:
            getpaymentIntentStatus ?? this.getpaymentIntentStatus,
        iapStatus: iapStatus ?? this.iapStatus,
      );

  @override
  String toString() {
    return 'PackagesState: {purchaseStatus:$purchaseStatus, getpaymentIntentStatus: $getpaymentIntentStatus, iapStatus: $iapStatus, ${super.toString()} }';
  }
}
