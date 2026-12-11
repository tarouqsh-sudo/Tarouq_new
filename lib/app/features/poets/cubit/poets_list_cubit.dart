import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/followers_and_following/repo/followers_and_following_repo.dart';
import 'package:tarouq/app/features/poets/repo/poets_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

part 'poets_list_state.dart';

class PoetsListCubit extends Cubit<PoetsListState> {
  List<UserModel> _originalCountedItems =
      []; // Add this line for storing original counted items
  final PoetsRepo repo;
  final FollowersAndFollowingRepo followRepo;
  late final PaginationHelper<UserModel> _paginationHelper;

  PoetsListCubit(this.repo, this.followRepo) : super(const PoetsListState()) {
    _paginationHelper = PaginationHelper<UserModel>(
        (int page, Map<String, dynamic> params) async =>
            await repo.fetchPoetsList(
              page: page,
              search: params['query'] as String?,
            ));
  }

  String? _currentQuery;

  Future<void> fetchPoetsList({bool refresh = false}) async {
    emit(state.copyWith(
        status: Status.loading, items: refresh == true ? [] : state.items));
    try {
      final result = await _paginationHelper
          .fetchData(refresh: refresh, params: {'query': _currentQuery});
      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(status: Status.failed));
    }
  }

  fetchCountedItems() async {
    emit(state.copyWith(countedItemsStatus: Status.loading));
    try {
      final result = await repo.fetchPoetsList(page: 1);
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

  Future<void> toggleFollow(int userId, {bool isPaginated = true}) async {
    final items = isPaginated ? state.items : state.countedItems!;
    final userIndex = items.indexWhere((user) => user.id == userId);
    if (userIndex == -1) return;

    final originalStatus = items[userIndex].status;

    try {
      emit(state.copyWith(toggleFollowStatus: Status.loading));

      final newStatus = originalStatus == FollowStatus.accepted ||
              originalStatus == FollowStatus.pending
          ? FollowStatus.rejected
          : FollowStatus.pending;

      final updatedItems = List<UserModel>.from(items);
      updatedItems[userIndex].status = newStatus;

      emit(state.copyWith(
        items: isPaginated ? updatedItems : state.items,
        countedItems: isPaginated ? state.countedItems : updatedItems,
        toggleFollowStatus: Status.loaded,
      ));

      if (originalStatus == FollowStatus.rejected) {
        await followRepo.followUser(userId);
      } else {
        await followRepo.unfollowUser(userId);
      }
    } catch (e) {
      final updatedItems = List<UserModel>.from(items);
      updatedItems[userIndex].status = originalStatus;

      emit(state.copyWith(
        items: isPaginated ? updatedItems : state.items,
        countedItems: isPaginated ? state.countedItems : updatedItems,
        toggleFollowStatus: Status.failed,
        error: e is CustomDioException ? e : null,
      ));
    }
  }

  void searchPoets(String query) async {
    _currentQuery = query;
    emit(state.copyWith(status: Status.loading, items: []));
    try {
      final result = await _paginationHelper.fetchData(
        refresh: true,
        params: {'query': query},
      );
      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(status: Status.failed));
    }
  }

  // Keep local search for counted items
  void searchCountedPoets(String query) {
    if (state.countedItems == null) return;

    if (query.isEmpty) {
      emit(state.copyWith(
          countedItems: _originalCountedItems)); // Use original counted items
      return;
    }

    final filteredItems = _originalCountedItems.where((poet) {
      // Use original counted items for filtering
      return poet.name.toLowerCase().contains(query.toLowerCase());
    }).toList();

    emit(state.copyWith(
      countedItems: filteredItems,
      // showNoData: filteredItems.isEmpty // Add showNoData flag
    ));
  }
}
