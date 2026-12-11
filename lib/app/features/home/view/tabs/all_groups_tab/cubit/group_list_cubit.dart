import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/home/repo/home_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';
import '../../../../../group/models/group_model.dart';
part 'group_list_state.dart';

class GroupListCubit extends Cubit<GroupListState> {
  final HomeRepo repo;
  late final PaginationHelper<GroupModel> _paginationHelper;
  List<GroupModel> _originalCountedItems = [];
  bool _showMyGroups = false;

  GroupListCubit(this.repo) : super(const GroupListState()) {
    _paginationHelper = PaginationHelper<GroupModel>(
        (int page, Map<String, dynamic> params) async =>
            await repo.fetchGroupList(
              page: page,
              search: params['query'] as String?,
              myGroups: params['myGroups'] as bool? ?? false,
            ));
  }

  String? _currentQuery;

  Future<void> fetchGroupList({bool refresh = false}) async {
    emit(state.copyWith(
        status: Status.loading, items: refresh == true ? [] : state.items));
    try {
      final result = await _paginationHelper.fetchData(
        refresh: refresh,
        params: {
          'query': _currentQuery,
          'myGroups': _showMyGroups,
        },
      );
      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax,
          showMyGroups: _showMyGroups));
    } on CustomDioException catch (e) {
      emit(state.copyWith(status: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(status: Status.failed));
    }
  }

  void toggleMyGroups(bool value) {
    _showMyGroups = value;
    fetchGroupList(refresh: true);
  }

  fetchCountedItems() async {
    emit(state.copyWith(countedItemsStatus: Status.loading));
    try {
      final result = await repo.fetchGroupList(page: 1);
      _originalCountedItems = result.data; // Store original counted items
      emit(state.copyWith(
          countedItems: result.data, countedItemsStatus: Status.loaded));
    } on CustomDioException catch (e) {
      emit(state.copyWith(countedItemsStatus: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(countedItemsStatus: Status.failed));
    }
  }

  Future<void> toggleFavorite(int groupId, {bool isDelete = false}) async {
    final currentItems = List<GroupModel>.from(state.items);
    final index = currentItems.indexWhere((item) => item.id == groupId);
    if (index != -1) {
      currentItems[index].isFavorite = !isDelete;
      emit(state.copyWith(
          items: currentItems, favoriteStatus: FavoriteStatus.loading));
    }

    try {
      await repo.toggleGroupFavorite(groupId, isDelete: isDelete);
      emit(state.copyWith(
          favoriteStatus:
              isDelete ? FavoriteStatus.deleted : FavoriteStatus.added));
    } catch (e) {
      if (index != -1) {
        currentItems[index].isFavorite = isDelete;
        emit(state.copyWith(
          items: currentItems,
          favoriteStatus: FavoriteStatus.failed,
        ));
      }
    }
  }

  Future<void> toggleFavoriteFromCountedList(int groupId,
      {bool isDelete = false}) async {
    final currentItems = List<GroupModel>.from(state.countedItems!);
    final index = currentItems.indexWhere((item) => item.id == groupId);
    if (index != -1) {
      currentItems[index].isFavorite = !isDelete;
      emit(state.copyWith(
          countedItems: currentItems, favoriteStatus: FavoriteStatus.loading));
    }

    try {
      await repo.toggleGroupFavorite(groupId, isDelete: isDelete);
      emit(state.copyWith(
          favoriteStatus:
              isDelete ? FavoriteStatus.deleted : FavoriteStatus.added));
    } catch (e) {
      if (index != -1) {
        currentItems[index].isFavorite = isDelete;
        emit(state.copyWith(
          countedItems: currentItems,
          favoriteStatus: FavoriteStatus.failed,
        ));
      }
    }
  }

  /// We were blocked from [groupId] (41a): Laravel leaves it out of our
  /// lists from now on; drop the copies we already have.
  void removeGroup(int groupId) {
    emit(state.copyWith(
      items: state.items.where((g) => g.id != groupId).toList(),
      countedItems:
          state.countedItems?.where((g) => g.id != groupId).toList(),
    ));
  }

  /// We joined or left [groupId]: mark it on the cards that show it. A duel
  /// that isn't in a list (opened from a later page, a notification or a
  /// search) leaves that list alone: the list used to be set loading first
  /// and never set back, so the home's duels stayed on their placeholders
  /// until a pull to refresh.
  void updateGroupJoinStatus(int groupId, bool isJoined) {
    // Update main list
    if (state.items.isNotEmpty) {
      final items = List<GroupModel>.from(state.items);
      final index = items.indexWhere((item) => item.id == groupId);
      if (index != -1) {
        // The card changes in place: loading first, so the list redraws.
        emit(state.copyWith(status: Status.loading));
        items[index].isJoined = isJoined;
        emit(state.copyWith(items: items, status: Status.loaded));
      }
    }

    // Update counted items list
    if (state.countedItems != null && state.countedItems!.isNotEmpty) {
      final countedItems = List<GroupModel>.from(state.countedItems!);
      final countedIndex =
          countedItems.indexWhere((item) => item.id == groupId);
      if (countedIndex != -1) {
        emit(state.copyWith(countedItemsStatus: Status.loading));
        countedItems[countedIndex].isJoined = isJoined;
        emit(state.copyWith(
            countedItems: countedItems, countedItemsStatus: Status.loaded));
      }
    }
  }

  void searchGroups(String query) async {
    _currentQuery = query;
    emit(state.copyWith(status: Status.loading, items: []));
    try {
      final result = await _paginationHelper
          .fetchData(refresh: true, params: {'query': query});
      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax));
    } on CustomDioException catch (e) {
      emit(state.copyWith(status: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(status: Status.failed));
    }
  }

  void searchCountedGroups(String query) {
    if (state.countedItems == null) return;

    if (query.isEmpty) {
      emit(state.copyWith(
          countedItems: _originalCountedItems)); // Use original counted items
      return;
    }

    final filteredItems = _originalCountedItems.where((group) {
      // Use original counted items for filtering
      return group.name.toLowerCase().contains(query.toLowerCase());
    }).toList();

    emit(state.copyWith(
      countedItems: filteredItems,
      // showNoData: filteredItems.isEmpty
    ));
  }
}
