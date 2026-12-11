import 'package:dio/dio.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/utils/app_constants.dart';

import 'interceptors/logger_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/request_interceptor.dart';
import 'interceptors/response_interceptor.dart';

enum HttpMethod { post, get, put, delete, patch }

class ApiClient {
  final dio = createDio();

  ApiClient._internal();

  static final _singleton = ApiClient._internal();

  factory ApiClient() => _singleton;


  static Dio createDio() {
    var dio = Dio(
      BaseOptions(
          baseUrl: Endpoints.baseUrl,
          // followRedirects: false,
          receiveTimeout: const Duration(seconds: 60),
          // 30 seconds
          connectTimeout: const Duration(seconds: 60),
          sendTimeout: const Duration(seconds: 60),
          headers: {
            "Accept": "application/json",
            "Accept-Language": AppConstants.serverLanguage,
            "X-Version": AppConstants.appVersion,
          }),
    );
    dio.interceptors.addAll({
      LoggerInterceptor(
        logRequestTimeout: false,
        logRequestHeaders: true,
        logResponseHeaders: false,
      ),
      RequestInterceptors(dio),
      ErrorInterceptor(),
      ResponseInterceptor(dio),
    });
    return dio;
  }

  Future<Map<String, dynamic>> uploadMedia({
    required String endpoint,
    String? filePath,
    String? fileName,
    Map<String, dynamic>? additionalData,
    HttpMethod method = HttpMethod.post,
  }) async {
    final map = <String, dynamic>{};

    if (filePath != null && fileName != null) {
      map[fileName] = await MultipartFile.fromFile(filePath);
    }

    if (additionalData != null) {
      additionalData.forEach((key, value) {
        if (value is List) {
          for (var i = 0; i < value.length; i++) {
            map['$key[$i]'] = value[i];
          }
        } else {
          map[key] = value;
        }
      });
    }

    final formData = FormData.fromMap(map);
    return await defaultRequest(endpoint, formData,
        method: method, isMultipart: true);
  }

  Future<dynamic> defaultRequest(
    String endpoint,
    dynamic data, {
    bool? withToken = true,
    String? customToken,
    bool isMultipart = false,
    HttpMethod method = HttpMethod.post,
  }) async {
    final options = Options(
        method: method.name,
        extra: {'token': withToken, 'customToken': customToken},
        contentType: isMultipart ? 'multipart/form-data' : 'application/json');
    final res =
        await ApiClient().dio.request(endpoint, data: data, options: options);

    return res.data;
  }
}
