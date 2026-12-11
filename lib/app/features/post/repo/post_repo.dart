import 'dart:io';

import 'package:tarouq/app/features/post/model/post_comments_model.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';

class PostRepo {
  Future<PostModel> fetchPost(int postId) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.post(postId: postId), {},
        method: HttpMethod.get);
    return PostModel.fromJson(res['data']);
  }

  Future<PostModel> createUpdatePost(File? file, String? content,
      {int? postId, bool? isPublic}) async {
    final res = file != null
        ? await ApiClient().uploadMedia(
            endpoint: Endpoints.post(postId: postId),
            filePath: file.path,
            fileName: 'media',
            additionalData: content != null
                ? {"content": content, "is_public": isPublic.toString()}
                : {"is_public": isPublic.toString()})
        : await ApiClient().defaultRequest(
            Endpoints.post(postId: postId),
            {"content": content, "is_public": isPublic.toString()},
            method: postId != null ? HttpMethod.post : HttpMethod.post,
          );

    return PostModel.fromJson(res['data']);
  }

  Future<void> visitPost(int postId) async {
    await ApiClient().defaultRequest(Endpoints.visitApi(postId), {},
        method: HttpMethod.post);
  }

  Future<void> delete(int postId) async {
    await ApiClient().defaultRequest(Endpoints.post(postId: postId), {},
        method: HttpMethod.delete);
  }

  Future<void> likeOnPost(int postId, {bool isDelete = false}) async {
    await ApiClient().defaultRequest(Endpoints.likeOnPost(postId), {},
        method: isDelete ? HttpMethod.delete : HttpMethod.post);
  }

  Future<void> likeOnComment(int commentId, {bool isDelete = false}) async {
    await ApiClient().defaultRequest(Endpoints.likeOnComment(commentId), {},
        method: isDelete ? HttpMethod.delete : HttpMethod.post);
  }

  Future<CommentData?> commentOnPost(int postId, int? commentId,
      {bool isDelete = false, String? comment}) async {
    var res = isDelete
        ? await ApiClient().defaultRequest(
            Endpoints.deleteCommentOnPost(commentId), {"post_id": postId},
            method: HttpMethod.delete)
        : await ApiClient().defaultRequest(
            Endpoints.addCommentOnPost(commentId),
            {"post_id": postId, "content": comment},
            method: HttpMethod.post);
    return res['data'].isNotEmpty ? CommentData.fromJson(res['data']) : null;
  }

  Future<PostCommentModelData> fetchComments(
      {required int? page, required int? postId}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.postComments(page: page, postId: postId), {},
        method: HttpMethod.get);
    return PostCommentsModel.fromJson(res).data;
  }
}
