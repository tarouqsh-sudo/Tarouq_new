part of 'gifts_cubit.dart';

class GiftsState extends PaginatedState<RecievedGiftInfo> {
  final Status sendGiftStatus;

  const GiftsState(
      {super.status = Status.initial,
      super.items = const [],
      super.hasReachedMax = false,
      super.error,
      this.sendGiftStatus = Status.initial});

  @override
  List<Object?> get props => [...super.props, sendGiftStatus];

  @override
  GiftsState copyWith({
    Status? status,
    List<RecievedGiftInfo>? items,
    bool? hasReachedMax,
    CustomDioException? error,
    Status? sendGiftStatus,
  }) =>
      GiftsState(
          status: status ?? this.status,
          items: items ?? this.items,
          hasReachedMax: hasReachedMax ?? this.hasReachedMax,
          error: error ?? this.error,
          sendGiftStatus: sendGiftStatus ?? this.sendGiftStatus);
}
