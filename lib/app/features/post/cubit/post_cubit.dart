import 'dart:developer';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/post/model/post_comments_model.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/post/repo/post_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

part 'post_state.dart';

class PostCubit extends Cubit<PostState> {
  final PostRepo repo;
  late final PaginationHelper<CommentData> _paginationHelper;
  final UserBox box;

  PostCubit(this.repo, this.box) : super(const PostState()) {
    _paginationHelper = PaginationHelper<CommentData>(
      (page, params) async =>
          await repo.fetchComments(page: page, postId: params['postId'] as int),
    );
  }

  Future<void> fetchPostComments(
      {bool refresh = false, required int postId}) async {
    emit(state.copyWith(
      status: Status.loading,
      items: refresh ? [] : state.items,
      currentUserId: getCurrentUserId(),
    ));
    try {
      final result = await _paginationHelper
          .fetchData(refresh: refresh, params: {"postId": postId});
      emit(state.copyWith(
        status: Status.loaded,
        items: result.data,
        hasReachedMax: result.hasReachedMax,
      ));
    } catch (e) {
      emit(state.copyWith(status: Status.failed));
    }
  }

  Future<void> likeOnPost(int postId, {bool isDelete = false}) async {
    emit(state.copyWith(likeStatus: LikeStatus.loading));
    try {
      await repo.likeOnPost(postId, isDelete: isDelete);
      emit(state.copyWith(
        likeStatus: isDelete ? LikeStatus.deleted : LikeStatus.added,
      ));
    } catch (e) {
      emit(state.copyWith(likeStatus: LikeStatus.failed));
    }
  }

  Future<void> likeOnComment(int commentId, {bool isDelete = false}) async {
    final currentItems = List<CommentData>.from(state.items);
    final index = currentItems.indexWhere((item) => item.id == commentId);
    if (index != -1) {
      currentItems[index].likeStatus = !isDelete;
      currentItems[index].likeCount += isDelete ? -1 : 1;
      emit(state.copyWith(
          items: currentItems, likeOnCommentStatus: LikeStatus.loading));
    }

    try {
      await repo.likeOnComment(commentId, isDelete: isDelete);
      emit(state.copyWith(
          likeOnCommentStatus:
              isDelete ? LikeStatus.deleted : LikeStatus.added));
    } catch (e) {
      if (index != -1) {
        currentItems[index].likeStatus = isDelete;
        currentItems[index].likeCount += isDelete ? 1 : -1;
        emit(state.copyWith(
          items: currentItems,
          likeOnCommentStatus: LikeStatus.failed,
        ));
      }
    }
  }

  Future<void> addComment(int postId, String comment) async {
    final currentItems = List<CommentData>.from(state.items);
    final user = box.getUser()!;
    final tempComment = CommentData(
      id: DateTime.now().millisecondsSinceEpoch,
      postId: postId,
      parentId: postId,
      likeCount: 0,
      content: comment,
      userId: user.id,
      userName: user.name,
      userImage: user.image,
      likeStatus: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    currentItems.add(tempComment);
    emit(state.copyWith(
      items: currentItems,
      addCommentStatus: Status.loading,
    ));

    try {
      final response = await repo.commentOnPost(postId, null, comment: comment);

      currentItems[currentItems.length - 1] = response!;
      emit(state.copyWith(
        items: currentItems,
        addCommentStatus: Status.loaded,
      ));
    } catch (e) {
      currentItems.removeLast();
      emit(state.copyWith(
        items: currentItems,
        addCommentStatus: Status.failed,
      ));
    }
  }

  Future<void> removeComment(int postId, int commentId) async {
    final currentItems = List<CommentData>.from(state.items);
    final index = currentItems.indexWhere((item) => item.id == commentId);

    if (index == -1) return;

    final deletedComment = currentItems[index];
    currentItems.removeAt(index);

    // If this wasn't the last comment, move it to the end before removing
    if (index != currentItems.length) {
      currentItems.add(deletedComment);
      currentItems.removeAt(currentItems.length - 1);
    }

    emit(state.copyWith(
      items: currentItems,
      deleteCommentStatus: Status.loading,
    ));

    try {
      await repo.commentOnPost(postId, commentId, isDelete: true);
      emit(state.copyWith(deleteCommentStatus: Status.loaded));
    } catch (e) {
      print("error: $e");
      currentItems.add(deletedComment); // Add back to the end
      emit(state.copyWith(
        items: currentItems,
        deleteCommentStatus: Status.failed,
      ));
    }
  }

  Future<void> createOrUpdatePost(File? file, String? content,
      {int? postId, bool? isPublic}) async {
    emit(state.copyWith(createOrUpdatePostStatus: Status.loading, error: null));
    try {
      final post = await repo.createUpdatePost(file, content,
          postId: postId, isPublic: isPublic);
      emit(state.copyWith(
          createOrUpdatePostStatus: Status.loaded,
          post: post,
          updatedPost: postId != null ? post : null));
    } catch (e) {
      emit(state.copyWith(
          createOrUpdatePostStatus: Status.failed,
          error: e is CustomDioException ? e : null));
    }
  }

  Future<void> deletePost(int postId) async {
    emit(state.copyWith(deletePostStatus: Status.loading));
    try {
      await repo.delete(postId);
      emit(state.copyWith(
          deletePostStatus: Status.loaded, deletedPostId: postId));
    } catch (e) {
      emit(state.copyWith(
          deletePostStatus: Status.failed,
          error: e is CustomDioException ? e : null));
    }
  }

  Future<void> visitPost(int postId) async {
    try {
      await repo.visitPost(postId);
    } catch (e) {
      log(e.toString());
    }
  }

  int? getCurrentUserId() => box.getUser()?.id;
}
