import 'package:tarouq/app/features/home/model/banner_model.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/model/post_list_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/utils/app_enums.dart';

import '../view/tabs/all_groups_tab/model/group_list_model.dart';

class HomeRepo {
  Future<GroupListData> fetchGroupList({
    GroupTypes? type,
    required int? page,
    String? search,
    bool myGroups = false,
  }) async {
    final endpoint = myGroups
        ? Endpoints.myGroups(
            page: page, type: type?.name, search: search)
        : Endpoints.competitionList(
            page: page, type: type?.name, search: search);

    var res =
        await ApiClient().defaultRequest(endpoint, {}, method: HttpMethod.get);
    return GroupListModel.fromJson(res).data;
  }

  Future<void> toggleGroupFavorite(int groupId, {bool isDelete = false}) async {
    await ApiClient().defaultRequest(Endpoints.toggleGroupFavorite(groupId), {},
        method: isDelete ? HttpMethod.delete : HttpMethod.post);
  }

  Future<PostListData> fetchBlogsList({required int? page}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.postsList(page: page), {},
        method: HttpMethod.get);
    return PostsListModel.fromJson(res).data;
  }

  Future<List<BannerModelData>> fetchBanner() async {
    var res = await ApiClient()
        .defaultRequest(Endpoints.banner, {}, method: HttpMethod.get);
    return BannerModel.fromJson(res).data;
  }
}
