import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:tarouq/core/api/errors/backend_error.dart';

enum ErrorType {
  badRequest,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  internalServerError,
  noInternetConnection,
  deadlineExceeded,
  custom,
  unprocessableContent,
  subscriptionExpired,

  /// 429: too many calls in a short time.
  tooManyRequests,

  /// 503: Laravel (auth / permission check) unavailable. Retry later and
  /// keep the session.
  serviceUnavailable,
  unknown,
}

class CustomDioException extends DioException {
  final ErrorType errorType;
  final String? message;
  final IconData? icon;
  final BackendError? backendError;

  CustomDioException(
      RequestOptions r, Response<dynamic>? response, this.errorType,
      [this.message, this.icon, this.backendError])
      : super(requestOptions: r, response: response);

  factory CustomDioException.fromDioError(DioError dioError) {
    ErrorType errorType;
    String? message;
    IconData? icon;
    BackendError? backendError;

    try {
      final data = dioError.response?.data;
      // A path with no route (or a body that isn't JSON) gets the web
      // server's HTML page, not the envelope.
      if (data is Map<String, dynamic>) {
        backendError = BackendError.fromJson(data);
      }
    } catch (e) {
      log('Error parsing backend error: $e');
    }

    switch (dioError.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        errorType = ErrorType.deadlineExceeded;
        message = 'لايوجد اتصال بالانترنت. يرجى المحاولة لاحقًا.';
        icon = Icons.timer;
        break;
      case DioExceptionType.badResponse:
        switch (dioError.response?.statusCode) {
          case 400:
            errorType = ErrorType.badRequest;
            message = 'طلبك غير صالح. تحقق من البيانات المدخلة.';
            icon = Icons.warning;
            break;
          case 401:
            errorType = ErrorType.unauthorized;
            message = 'غير مصرح لك. يرجى تسجيل الدخول للوصول.';
            icon = Icons.lock;
            break;
          case 403:
            errorType = ErrorType.forbidden;
            message = 'ليس لديك الإذن للوصول إلى هذا المورد.';
            icon = Icons.security;
            break;
          case 404:
            errorType = ErrorType.notFound;
            message = 'المورد غير موجود. تحقق من الرابط.';
            icon = Icons.search_off;
            break;
          case 409:
            errorType = ErrorType.conflict;
            message = 'حدث تعارض. يرجى المحاولة مرة أخرى.';
            icon = Icons.warning_amber;
            break;
          case 410:
            errorType = ErrorType.subscriptionExpired;
            message =
                'لقد انتهت صلاحية الاشتراك الخاص بك. يرجى تجديد الاشتراك للاستمرار.';
            icon = Icons.paid_outlined;
            break;
          case 422:
            errorType = ErrorType.unprocessableContent;
            message = 'محتوى غير قابل للمعالجة. تحقق من البيانات المدخلة.';
            icon = Icons.error_outline;
            break;
          case 429:
            errorType = ErrorType.tooManyRequests;
            message = 'محاولات كثيرة. يرجى الانتظار قليلاً ثم المحاولة مرة أخرى.';
            icon = Icons.hourglass_bottom;
            break;
          case 503:
            errorType = ErrorType.serviceUnavailable;
            message = 'الخدمة غير متاحة حالياً. يرجى المحاولة بعد قليل.';
            icon = Icons.cloud_off;
            break;
          case 500:
            errorType = ErrorType.internalServerError;
            message = 'خطأ داخلي في الخادم. يرجى المحاولة لاحقًا.';
            icon = Icons.error;
            break;
          default:
            errorType = ErrorType.unknown;
            message = 'خطأ غير معروف. يرجى الاتصال بالدعم التقني.';
            icon = Icons.question_mark;
            break;
        }
        break;
      case DioExceptionType.cancel:
        return CustomDioException(dioError.requestOptions, dioError.response,
            ErrorType.unknown, "تم إلغاء الطلب. يمكنك المحاولة مرة أخرى.");

      case DioExceptionType.unknown:
        errorType = ErrorType.unknown;
        message = dioError.message;
        icon = Icons.question_mark;
        break;
      default:
        errorType = ErrorType.noInternetConnection;
        message = 'لا يوجد اتصال بالإنترنت. تحقق من إعدادات الشبكة لديك.';
        icon = Icons.wifi_off;
        break;
    }

    return CustomDioException(dioError.requestOptions, dioError.response,
        errorType, message, icon, backendError);
  }

  /// The backend answers a login attempt with an unverified account with a 400
  /// whose message is "حسابك بحاجة لتأكيد". In that case we offer the user a
  /// shortcut to the OTP screen instead of a plain error dialog.
  bool get accountNeedsVerification {
    if (response?.statusCode != 400) return false;
    final text =
        '${backendError?.message ?? ''} ${backendError?.errorsString ?? ''}'
            .toLowerCase();
    return text.contains('بحاجة لتأكيد') ||
        text.contains('بحاجة إلى تأكيد') ||
        text.contains('تأكيد الحساب') ||
        text.contains('غير مفعل') ||
        text.contains('not verified') ||
        text.contains('needs verification');
  }

  /// 39a: the server refused an uploaded picture (format other than jpg,
  /// jpeg, png, webp or heic, or over 5 MB): a 422 that names the image.
  bool get imageRejected {
    if (response?.statusCode != 422) return false;
    final text =
        '${backendError?.message ?? ''} ${backendError?.errorsString ?? ''}'
            .toLowerCase();
    return text.contains('image') || text.contains('صورة');
  }

  /// What to tell the user when a picture is refused.
  static const imageRejectedMessage =
      'صيغة الصورة غير مدعومة أو الحجم أكبر من 5MB';

  @override
  String toString() => backendError?.errorsString ?? message ?? '';
}
