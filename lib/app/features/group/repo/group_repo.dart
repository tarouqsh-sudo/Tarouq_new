import 'package:dio/dio.dart';
import 'dart:io';
import 'package:tarouq/app/features/group/models/group_block.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/app/features/group/models/comment_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/utils/app_enums.dart';

import '../models/dto/create_group_dto.dart';
import '../models/group_model.dart';
import '../models/invite_suggestion.dart';

class GroupRepo {
  Future<GroupModel> saveGroup({
    required CreateGroupDto dto,
    int? groupId,
  }) async {
    final endpoint = groupId != null
        ? Endpoints.updateGroup(groupId!)
        : Endpoints.createGroup;

    var res;
    if (dto.image != null) {
      res = await ApiClient().uploadMedia(
        endpoint: endpoint,
        fileName: 'image',
        additionalData: dto.toJson(),
        filePath: dto.image!.path,
      );
    } else {
      res = await ApiClient()
          .defaultRequest(endpoint, dto.toJson(), withToken: true);
    }
    return GroupModel.fromJson(res['data']);
  }

  /// Uploads a verse or a mawal (m4a/AAC, max 10 MB; verse ≤ 60 s, mawal
  /// ≤ 120 s). The socket then only carries the returned `audioId`.
  /// Returns `{ url, audioId, durationMs, kind }`; `durationMs` is the
  /// server's measurement.
  Future<Map<String, dynamic>> uploadDuelAudio({
    required int groupId,
    required File file,
    required String kind,
  }) async {
    final form = FormData.fromMap({
      'kind': kind,
      'audio': await MultipartFile.fromFile(
        file.path,
        filename: '$kind.m4a',
        contentType: DioMediaType('audio', 'mp4'),
      ),
    });
    final res = await ApiClient().defaultRequest(
        Endpoints.duelAudioUpload(groupId), form,
        isMultipart: true);
    return Map<String, dynamic>.from(res['data']);
  }

  /// 41b: who this duel's hosts blocked, newest first as the server sends.
  Future<List<GroupBlock>> fetchBlocks({required int groupId}) async {
    final res = await ApiClient().defaultRequest(
        Endpoints.groupBlocks(groupId), {},
        method: HttpMethod.get);
    final data = res['data'];
    return data is List
        ? data
            .whereType<Map>()
            .map((b) => GroupBlock.fromJson(Map<String, dynamic>.from(b)))
            .toList()
        : const [];
  }

  /// 41b: a host blocks [userId] from the duel. Laravel saves it and the
  /// realtime server takes them out of the room (`group:kicked`).
  Future<void> blockUser({required int groupId, required int userId}) =>
      ApiClient().defaultRequest(
          Endpoints.groupBlocks(groupId), {'user_id': userId});

  /// 41b: a host lets [userId] back into the duel.
  Future<void> unblockUser({required int groupId, required int userId}) =>
      ApiClient().defaultRequest(Endpoints.groupBlock(groupId, userId), {},
          method: HttpMethod.delete);

  /// Comment over REST (only when the socket is down: there is no
  /// idempotency key, so sending both ways would post it twice). The room
  /// still gets receive:comment.
  Future<Comment> postComment({required int groupId, required String comment}) async {
    final res = await ApiClient().defaultRequest(
        Endpoints.postComment, {'groupId': groupId, 'comment': comment});
    return Comment.fromJson(Map<String, dynamic>.from(res['data']));
  }

  /// The live duel snapshot (same object as the socket's `group:state`).
  /// Null when nobody has opened the duel yet (404).
  Future<Map<String, dynamic>?> getDuelState({required int groupId}) async {
    try {
      final res = await ApiClient().defaultRequest(
          Endpoints.duelState(groupId), {},
          method: HttpMethod.get);
      final data = res['data'];
      return data is Map ? Map<String, dynamic>.from(data) : null;
    } on CustomDioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<void> inviteUser(
      {required int userId,
      required int groupId,
      required InvitedUserRole role}) async {
    await ApiClient().defaultRequest(Endpoints.invite,
        {'user_id': userId, 'role': role.name, "group_id": groupId});
  }

  /// 35: who matches [q] on the invite sheet, as rows to pick from.
  Future<List<InviteSuggestion>> fetchInviteSuggestions(
      {required int groupId,
      required String q,
      required InvitedUserRole role}) async {
    final res = await ApiClient().defaultRequest(
        Endpoints.inviteSuggestions(groupId: groupId, q: q, role: role.name),
        {},
        method: HttpMethod.get);
    final data = res is Map ? res['data'] : null;
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => InviteSuggestion.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Accepts or rejects a poet's join request from the live room (30a).
  /// Doesn't touch the socket. The response body comes back: its `data` is
  /// null when another host already answered the request.
  Future<dynamic> answerJoinRequest(
      {required int groupId,
      required int poetId,
      required bool accept}) async {
    return ApiClient().defaultRequest(Endpoints.acceptOrRejectInviteRequest, {
      'group_id': groupId,
      'role': 'poet',
      'status': accept ? 'accepted' : 'rejected',
      'user_id': poetId,
    });
  }

  Future<void> joinGroup({required int groupId, String role = "user"}) async {
    await ApiClient().defaultRequest(
        Endpoints.joinGroup, {"group_id": groupId, 'role': role});
  }

  Future<void> leaveGroup({required int groupId}) async {
    await ApiClient()
        .defaultRequest(Endpoints.leaveGroup, {"group_id": groupId});
  }

  Future<GroupModel> getGroupDetail({required int groupId}) async {
    final res = await ApiClient().defaultRequest(
        Endpoints.groupDetail(groupId), {},
        method: HttpMethod.get);
    return GroupModel.fromJson(res['data']);
  }

  Future<CommentListData> fetchGroupComments(
      {required int? page, required int? groupId}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.groupComments(page: page, groupId: groupId), {},
        method: HttpMethod.get);
    return CommentListModel.fromJson(res).data;
  }
}
