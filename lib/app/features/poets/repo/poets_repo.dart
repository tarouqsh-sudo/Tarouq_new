import 'package:tarouq/app/features/poets/model/poets_list_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';

class PoetsRepo {
  Future<UsersListData> fetchPoetsList({
    required int? page,
    String? search,
  }) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.poetsList(page: page, search: search), {},
        method: HttpMethod.get);
    return UsersListModel.fromJson(res).data;
  }
}
