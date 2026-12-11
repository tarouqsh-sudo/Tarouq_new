import 'package:tarouq/app/features/app_configuration/models/config_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';

class ConfigRepo {
  Future<ConfigModel> fetchConfig() async {
    var res = await ApiClient()
        .defaultRequest(Endpoints.config, {}, method: HttpMethod.get);
    return ConfigModel.fromJson(res['data']);
  }
}
