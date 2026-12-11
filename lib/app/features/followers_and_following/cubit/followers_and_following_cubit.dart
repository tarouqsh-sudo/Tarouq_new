import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/followers_and_following/model/followers_and_following_model.dart';
import 'package:tarouq/app/features/followers_and_following/repo/followers_and_following_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';
import 'package:tarouq/core/base_states/base_states.dart';

part 'followers_and_following_state.dart';

class FollowersAndFollowingCubit extends Cubit<FollowersAndFollowingState> {
  final FollowersAndFollowingRepo repo;
  late final PaginationHelper<FollowingDetail> _followersPaginationHelper;
  late final PaginationHelper<FollowingDetail> _followingPaginationHelper;

  FollowersAndFollowingCubit({required this.repo})
      : super(const FollowersAndFollowingState()) {
    _followersPaginationHelper = PaginationHelper<FollowingDetail>(
        (int page, data) async => await repo.getFollowers(
            page: page, type: data['type'], uid: data['uid']));
    _followingPaginationHelper = PaginationHelper<FollowingDetail>(
        (int page, data) async => await repo.getFollowing(
            page: page, type: data['type'], uid: data['uid']));
  }

  Future<void> getFollowers(
      {bool refresh = false, type = 'all', int? uid}) async {
    emit(state.copyWith(
        followersState: state.followersState.copyWith(
            status: Status.loading,
            items: refresh ? [] : state.followersState.items)));
    try {
      final result = await _followersPaginationHelper
          .fetchData(refresh: refresh, params: {"type": type, "uid": uid});
      emit(state.copyWith(
        followersState: state.followersState.copyWith(
            status: Status.loaded,
            items: result.data,
            hasReachedMax: result.hasReachedMax),
      ));
    } on CustomDioException catch (e) {
      emit(state.copyWith(
          followersState:
              state.followersState.copyWith(status: Status.failed, error: e)));
    } catch (e) {
      emit(state.copyWith(
        followersState: state.followersState.copyWith(status: Status.failed),
      ));
    }
  }

  Future<void> getFollowing(
      {bool refresh = false, int? uid, String type = 'all'}) async {
    emit(state.copyWith(
      followingState: state.followingState.copyWith(
          status: Status.loading,
          items: refresh ? [] : state.followingState.items),
    ));
    try {
      final result = await _followingPaginationHelper
          .fetchData(refresh: refresh, params: {"type": type, "uid": uid});

      emit(state.copyWith(
        followingState: state.followingState.copyWith(
            status: Status.loaded,
            items: result.data,
            hasReachedMax: result.hasReachedMax),
      ));
    } on CustomDioException catch (e) {
      emit(state.copyWith(
          followingState:
              state.followingState.copyWith(status: Status.failed, error: e)));
    } catch (e) {
      print(e.toString());
      emit(state.copyWith(
          followingState:
              state.followingState.copyWith(status: Status.failed)));
    }
  }

  Future<void> toggleFollow(int userId) async {
    final userIndex = state.followingState.items
        .indexWhere((followDetail) => followDetail.user.id == userId);

    final originalStatus = state.followingState.items[userIndex].status;

    try {
      emit(state.copyWith(toggleFollowStatus: Status.loading));
      final newStatus = originalStatus == FollowStatus.accepted ||
              originalStatus == FollowStatus.pending
          ? FollowStatus.rejected
          : FollowStatus.pending;
      final updatedItems =
          List<FollowingDetail>.from(state.followingState.items);
      updatedItems[userIndex].status = newStatus;

      emit(state.copyWith(
        followingState: state.followingState.copyWith(items: updatedItems),
        toggleFollowStatus: Status.loaded,
      ));

      if (originalStatus == FollowStatus.rejected) {
        await repo.followUser(userId);
      } else {
        await repo.unfollowUser(userId);
      }
    } catch (e) {
      final updatedItems =
          List<FollowingDetail>.from(state.followingState.items);
      updatedItems[userIndex].status = originalStatus;
      emit(state.copyWith(
        followingState: state.followingState.copyWith(
            items: updatedItems,
            status: Status.failed,
            error: e is CustomDioException ? e : null),
        toggleFollowStatus: Status.failed,
      ));
    }
  }

  Future<void> handleFollowRequest(int userId, bool accept) async {
    final userIndex = state.followersState.items
        .indexWhere((followDetail) => followDetail.user.id == userId);

    try {
      emit(state.copyWith(toggleFollowStatus: Status.loading));

      final updatedItems =
          List<FollowingDetail>.from(state.followersState.items);
      updatedItems[userIndex].status =
          accept ? FollowStatus.accepted : FollowStatus.rejected;

      emit(state.copyWith(
        followersState: state.followersState.copyWith(items: updatedItems),
        toggleFollowStatus: Status.loaded,
      ));

      if (accept) {
        await repo.acceptOrRejectFollowRequest(userId, true);
      } else {
        await repo.acceptOrRejectFollowRequest(userId, false);
      }
    } catch (e) {
      final updatedItems =
          List<FollowingDetail>.from(state.followersState.items);
      updatedItems[userIndex].status = FollowStatus.pending;

      emit(state.copyWith(
        followersState: state.followersState.copyWith(
          items: updatedItems,
          error: e is CustomDioException ? e : null,
        ),
        toggleFollowStatus: Status.failed,
      ));
    }
  }
}
