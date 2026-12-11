import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import 'package:tarouq/main.dart';

import '../errors/account_block.dart';
import '../errors/custom_errors.dart';

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioError err, ErrorInterceptorHandler handler) {
    final customException = CustomDioException.fromDioError(err);
    // 41a: an admin blocked the account (Node and Laravel, same body).
    final block = err.response?.statusCode == 403
        ? AccountBlock.fromBody(err.response?.data)
        : null;

    if (block != null) {
      Loader.dismiss();
      MyApp.navigatorKey.currentState!.context
          .read<AppWrapperCubit>()
          .accountBlocked(block.reason);
    } else if (err.response?.statusCode == 426) {
      Loader.dismiss();
      MyApp.navigatorKey.currentState!.context
          .read<AppWrapperCubit>()
          .forceUpdate();
    } else if (customException.errorType == ErrorType.unauthorized &&
        err.response?.statusCode == 401) {
      Loader.dismiss();
      MyApp.navigatorKey.currentState!.context.read<AppWrapperCubit>().clear();
    } else if (customException.errorType == ErrorType.subscriptionExpired &&
        err.response?.statusCode == 410) {
      Loader.dismiss();
      AppDialogs.showSubscriptionExpirationDialog(
          MyApp.navigatorKey.currentState!.context,
          fromBackendError: true);
    } else {
      handler.next(customException);
    }
  }
}
