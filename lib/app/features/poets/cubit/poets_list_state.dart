part of 'poets_list_cubit.dart';

class PoetsListState extends PaginatedState<UserModel> {
  final List<UserModel>? countedItems;
  final Status? countedItemsStatus;
  final Status toggleFollowStatus;

  const PoetsListState({
    this.countedItems,
    this.countedItemsStatus,
    this.toggleFollowStatus = Status.initial,
    super.status,
    super.error,
    super.items,
    super.hasReachedMax,
  });

  @override
  List<Object?> get props =>
      [...super.props, countedItems, countedItemsStatus, toggleFollowStatus];

  @override
  PoetsListState copyWith({
    Status? status,
    dynamic error,
    List<UserModel>? items,
    bool? hasReachedMax,
    List<UserModel>? countedItems,
    Status? countedItemsStatus,
    Status? toggleFollowStatus,
  }) =>
      PoetsListState(
          status: status ?? this.status,
          error: error ?? this.error,
          items: items ?? this.items,
          hasReachedMax: hasReachedMax ?? this.hasReachedMax,
          countedItems: countedItems ?? this.countedItems,
          countedItemsStatus: countedItemsStatus ?? this.countedItemsStatus,
          toggleFollowStatus: toggleFollowStatus ?? this.toggleFollowStatus);

  @override
  String toString() {
    return 'PoetsListState: { countedItems: ${countedItems?.length ?? 0}, countedItemsStatus: $countedItemsStatus, toggoleFollowStatus: $toggleFollowStatus, ${super.toString()} }';
  }
}
