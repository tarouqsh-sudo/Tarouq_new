part of 'poet_request_cubit.dart';

class PoetRequestState extends PaginatedState<PoetRequestModel> {
  final Status requestRespondStatus;

  const PoetRequestState(
      {super.status,
      super.error,
      super.items,
      super.hasReachedMax,
      this.requestRespondStatus = Status.initial});
  @override
  PoetRequestState copyWith(
      {Status? status,
      dynamic error,
      List<PoetRequestModel>? items,
      bool? hasReachedMax,
      Status? requestRespondStatus}) {
    return PoetRequestState(
        status: status ?? this.status,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
        error: error ?? this.error,
        requestRespondStatus:
            requestRespondStatus ?? this.requestRespondStatus);
  }

  @override
  List<Object?> get props => [...super.props, requestRespondStatus];

  @override
  String toString() {
    return 'PoetRequestState: {requestRespondStatus: $requestRespondStatus, ${super.toString()} }';
  }
}
