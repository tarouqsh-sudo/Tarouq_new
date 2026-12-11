import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/database/models/user_model.dart';

class ThemeRepo {
  Future<ThemeDetail> fetchThemeDetail() async {
    var res = await ApiClient()
        .defaultRequest(Endpoints.themeDetail, {}, method: HttpMethod.get);
    return ThemeDetail.fromJson(res['data']);
  }

  Future<ThemeDetail> switchToPaidTheme(int themeId, int groupId) async {
    var res = await ApiClient().defaultRequest(Endpoints.switchToPaidTheme,
        {'theme_id': themeId, "group_id": groupId});
    return ThemeDetail.fromJson(res['data']['theme']);
  }
}
