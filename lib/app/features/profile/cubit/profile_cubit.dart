import 'dart:developer';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/followers_and_following/repo/followers_and_following_repo.dart';
import 'package:tarouq/app/features/profile/models/dto/update_passwrod_dto.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/profile/models/dto/update_profile_dto.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

import '../repo/profile_repo.dart';

part 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepo profileRepo;
  final FollowersAndFollowingRepo followRepo;
  late final PaginationHelper<PostModel> _paginationHelper;
  int _currentIndex = 0;

  final UserBox box;

  ProfileCubit(
      {required this.profileRepo, required this.box, required this.followRepo})
      : super(const ProfileState()) {
    _paginationHelper = PaginationHelper<PostModel>((int page, data) async =>
        await profileRepo.fetchPersonalPosts(page: page, uid: data["uid"]));
  }

  init() => emit(const ProfileState());

  Future<void> fetchProfile() async {
    emit(state.copyWith(profileStatus: Status.loading));
    try {
      var user = await fetchUserLocalFirst();
      emit(state.copyWith(profileStatus: Status.loaded, profile: user));
    } on CustomDioException catch (e) {
      emit(state.copyWith(profileStatus: Status.failed, profileError: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(profileStatus: Status.failed));
    }
  }

  void setCurrentIndex(int index) {
    _currentIndex = index;
    if (_currentIndex + 5 >= state.items.length && !state.hasReachedMax) {
      fetchProfile();
    }
  }

  Future<UserModel> fetchUserLocalFirst() async {
    var user = box.getUser();
    //TODO: to make followers/following counts real time i disable localFetch for now
    //if (user == null) {
    if (true) {
      user = await profileRepo.fetchProfile();
      await box.saveOrUpdateUser(user);
    }
    return user;
  }

  Future<void> updatePassword(UpdatePasswordDto dto) async {
    emit(state.copyWith(updatePasswordStatus: Status.loading));
    try {
      await profileRepo.updatePasswordProfile(dto: dto);
      emit(state.copyWith(updatePasswordStatus: Status.loaded));
    } on CustomDioException catch (e) {
      emit(state.copyWith(updatePasswordStatus: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(updatePasswordStatus: Status.failed));
    }
  }

  void fetchMyBlogs({bool refresh = false, int? uid}) async {
    emit(state.copyWith(
        status: Status.loading,
        items: refresh ? [] : state.items,
        error: null));
    try {
      uid = uid ?? box.getUser()!.id;
      final result = await _paginationHelper
          .fetchData(refresh: refresh, params: {"uid": uid});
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

  Future<void> updateProfile(UpdateProfileDto dto) async {
    emit(state.copyWith(updateProfileStatus: Status.loading));
    try {
      var user = await profileRepo.updateProfile(dto: dto);
      await box.saveOrUpdateUser(user);
      emit(state.copyWith(updateProfileStatus: Status.loaded, profile: user));
    } on CustomDioException catch (e) {
      emit(state.copyWith(updateProfileStatus: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(updateProfileStatus: Status.failed));
    }
  }

  Future<void> fetchUserDetail(int userId) async {
    emit(state.copyWith(remoteUserStatus: Status.loading));
    try {
      var user = await profileRepo.fetchProfile(uid: userId);
      emit(state.copyWith(
          remoteUserStatus: Status.loaded, remoteUserProile: user));
    } on CustomDioException catch (e) {
      emit(state.copyWith(remoteUserStatus: Status.failed, profileError: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(remoteUserStatus: Status.failed));
    }
  }

  Future<void> toggleFollow() async {
    if (state.remoteUserProile == null) return;

    final originalStatus = state.remoteUserProile!.status;

    try {
      emit(state.copyWith(toggleFollowStatus: Status.loading));

      final newStatus = originalStatus == FollowStatus.accepted ||
              originalStatus == FollowStatus.pending
          ? FollowStatus.rejected
          : FollowStatus.pending;
      state.remoteUserProile!.status = newStatus;
      emit(state.copyWith(
          remoteUserProile: state.remoteUserProile,
          toggleFollowStatus: Status.loaded));

      if (originalStatus == FollowStatus.rejected) {
        await followRepo.followUser(state.remoteUserProile!.id);
      } else {
        await followRepo.unfollowUser(state.remoteUserProile!.id);
      }
    } catch (e) {
      state.remoteUserProile!.status = originalStatus;
      // final updatedUser =
      //     state.remoteUserProile!.copyWith(status: originalStatus);

      emit(state.copyWith(
        remoteUserProile: state.remoteUserProile,
        toggleFollowStatus: Status.failed,
        error: e is CustomDioException ? e : null,
      ));
    }
  }

  void handlePostDelete(int postId) {
    emit(state.copyWith(status: Status.loading));
    final updatedItems =
        state.items.where((post) => post.id != postId).toList();
    emit(state.copyWith(items: updatedItems, status: Status.loaded));
  }

  void handlePostUpdate(PostModel updatedPost) {
    final updatedItems = state.items.map((post) {
      if (post.id == updatedPost.id) {
        return updatedPost;
      }
      return post;
    }).toList();

    emit(state.copyWith(items: updatedItems, status: Status.loaded));
  }

  UserModel? getCachedUser() {
    return box.getUser();
  }

  void updateCachedUser(UserModel user) async {
    emit(state.copyWith(profileStatus: Status.loading));
    await box.saveOrUpdateUser(user);
    emit(state.copyWith(profileStatus: Status.loaded, profile: user));
  }

  /// 39a: our own `user:updated` (this phone or another): the header,
  /// drawer and profile show the new name and picture, without a reload.
  Future<void> applyOwnProfileUpdate(Map<String, dynamic> update) async {
    final me = getCachedUser();
    final name = update['name']?.toString();
    if (me == null || name == null || update['id']?.toString() != '${me.id}') {
      return;
    }
    final user = me.withProfile(
        name: name,
        username: update['username']?.toString(),
        image: update['image']?.toString());
    await box.saveOrUpdateUser(user);
    emit(state.copyWith(profile: user));
  }
}
