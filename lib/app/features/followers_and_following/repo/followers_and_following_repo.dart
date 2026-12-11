import 'package:tarouq/app/features/followers_and_following/model/followers_and_following_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';

class FollowersAndFollowingRepo {
  Future<FollowersAndFollowingModelData> getFollowers(
      {required int? page, String type = "all", int? uid}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.getFollowers(page: page, type: type, uid: uid), {},
        method: HttpMethod.get, withToken: uid != null ? false : true);

    return FollowersAndFollowingModel.fromJson(res).data;
  }

  Future<FollowersAndFollowingModelData> getFollowing(
      {required int? page, int? uid, String? type}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.getFollowing(page: page, uid: uid, type: type), {},
        method: HttpMethod.get, withToken: uid != null ? false : true);
    return FollowersAndFollowingModel.fromJson(res).data;
  }

  Future<void> followUser(int userId) async {
    await ApiClient().defaultRequest(Endpoints.follow(userId), {});
  }

  Future<void> unfollowUser(int userId) async {
    try {
      await ApiClient().defaultRequest(Endpoints.unfollow(userId), {});
    } on CustomDioException catch (e) {
      // 404: we don't follow this user (any more), which is the state the
      // button already shows.
      if (e.errorType != ErrorType.notFound) rethrow;
    }
  }

  Future<void> acceptOrRejectFollowRequest(int userId, bool isAccept) async {
    await ApiClient().defaultRequest(Endpoints.acceptOrReject,
        {'user_id': userId, 'status': isAccept ? "accepted" : "rejected"});
  }
}
