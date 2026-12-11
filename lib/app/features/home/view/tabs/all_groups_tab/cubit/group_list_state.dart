part of 'group_list_cubit.dart';

enum FavoriteStatus { initial, loading, added, deleted, failed }

class GroupListState extends PaginatedState<GroupModel> {
  final List<GroupModel>? countedItems;
  final Status? countedItemsStatus;
  final FavoriteStatus? favoriteStatus;
  final bool showMyGroups;

  const GroupListState({
    this.countedItems,
    this.countedItemsStatus,
    this.favoriteStatus,
    this.showMyGroups = false,
    super.status,
    super.error,
    super.items,
    super.hasReachedMax,
  });

  @override
  List<Object?> get props => [
        ...super.props,
        countedItems,
        countedItemsStatus,
        favoriteStatus,
        showMyGroups
      ];

  @override
  GroupListState copyWith(
          {Status? status,
          dynamic error,
          List<GroupModel>? items,
          bool? hasReachedMax,
          List<GroupModel>? countedItems,
          Status? countedItemsStatus,
          FavoriteStatus? favoriteStatus,
          bool? showMyGroups}) =>
      GroupListState(
        status: status ?? this.status,
        error: error ?? this.error,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
        countedItems: countedItems ?? this.countedItems,
        countedItemsStatus: countedItemsStatus ?? this.countedItemsStatus,
        favoriteStatus: favoriteStatus ?? this.favoriteStatus,
        showMyGroups: showMyGroups??this.showMyGroups
      );

  @override
  String toString() {
    return 'GroupListState: { countedItems: ${countedItems?.length ?? 0}, countedItemsStatus: $countedItemsStatus,favoriteStatus: $favoriteStatus , ${super.toString()} }';
  }
}
