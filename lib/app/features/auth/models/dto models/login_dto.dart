// To parse this JSON data, do
//
//     final LoginDto = LoginDtoFromJson(jsonString);

import 'dart:convert';

import 'package:tarouq/core/utils/app_enums.dart';

String loginDtoToJson(LoginDto data) => json.encode(data.toJson());

class LoginDto {
  final String phoneCode;
  final String phone;
  final String password;
  String? fcmToken;

  LoginDto({
    required this.phoneCode,
    required this.phone,
    required this.password,
    this.fcmToken,
  });

  Map<String, dynamic> toJson() => {
        "phone_code": phoneCode,
        "phone": phone,
        "password": password,
        "fcm_token": fcmToken,
      };
}

String twitterLoginDtoToJson(TwitterLoginDto data) =>
    json.encode(data.toJson());

class TwitterLoginDto {
  String? providerToken;
  AccountRole? accountRole;
  String? fcmToken;
  bool? isRegister = false;

  TwitterLoginDto({
    this.providerToken,
    this.accountRole,
    this.fcmToken,
    this.isRegister,
  });

  Map<String, dynamic> toJson() => {
        "provider_token": providerToken,
        "fcm_token": fcmToken,
        "is_register": isRegister,
        if (accountRole != null) "account_role": accountRole?.name,
      };
}
