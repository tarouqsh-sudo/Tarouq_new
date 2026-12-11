import 'package:tarouq/app/features/auth/models/dto%20models/change_password_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/check_code_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/send_code_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/login_dto.dart';
import 'package:tarouq/app/features/auth/models/dto%20models/register_dto.dart';
import 'package:tarouq/app/features/auth/models/authentication_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';

import '../models/dto models/logout_dto.dart';
import '../models/username_availability.dart';

class AuthRepo {
  Future<void> register({required RegisterDto dto}) async {
    await ApiClient()
        .defaultRequest(Endpoints.register, dto.toJson(), withToken: false);
  }

  Future<AuthenticationModel> login({required LoginDto dto}) async {
    var res = await ApiClient()
        .defaultRequest(Endpoints.login, dto.toJson(), withToken: false);
    return AuthenticationModel.fromJson(res);
  }

  Future<AuthenticationModel> twitterLogin({required TwitterLoginDto dto}) async {
    var res = await ApiClient()
        .defaultRequest(Endpoints.twitterLogin, dto.toJson(), withToken: false);
    return AuthenticationModel.fromJson(res);
  }

  Future<void> sendCode({required SendCodeDto dto}) async {
    await ApiClient()
        .defaultRequest(Endpoints.sendCode, dto.toJson(), withToken: false);
  }

  Future<AuthenticationModel> checkCode({required CheckCodeDto dto}) async {
    var res = await ApiClient()
        .defaultRequest(Endpoints.checkCode, dto.toJson(), withToken: false);
    return AuthenticationModel.fromJson(res);
  }

  Future<void> changePassword({required ChangePasswordDto dto}) async {
    await ApiClient().defaultRequest(Endpoints.changePassword, dto.toJson(),
        customToken: dto.customToken);
  }

  Future<void> logout({required LogoutDto dto}) async {
    await ApiClient().defaultRequest(Endpoints.logout, dto.toJson());
  }

  Future<void> deleteAccount() async {
    await ApiClient()
        .defaultRequest(Endpoints.deleteAccount, {}, method: HttpMethod.delete);
  }

  /// Public, 30 calls/min. A bad format or a reserved name is a 422.
  Future<UsernameAvailability> checkUsername(String username) async {
    final res = await ApiClient().defaultRequest(
        Endpoints.usernameAvailable(username), null,
        method: HttpMethod.get, withToken: false);
    return UsernameAvailability.fromJson(res['data']);
  }
}
