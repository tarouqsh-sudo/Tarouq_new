import 'package:dio/dio.dart';
import 'package:tarouq/core/utils/app_constants.dart';

import '../../database/secure/secure_storage.dart';

class RequestInterceptors extends QueuedInterceptorsWrapper {
  Dio dio;

  RequestInterceptors(this.dio);

  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    bool withSavedToken = options.extra['token'] ?? true;
    String? customToken = options.extra['customToken'];
    var token = await SecureStorage().getAccessToken();

    options.headers['X-Version'] = AppConstants.appVersion;
    options.headers['Accept-Language'] = AppConstants.serverLanguage;

    if (withSavedToken&&token!=null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    if (customToken != null) {
      options.headers['Authorization'] = 'Bearer $customToken';
    }
    return handler.next(options);
  }
}
