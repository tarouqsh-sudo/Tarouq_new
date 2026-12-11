// To parse this JSON data, do
//
//     final registerModel = registerModelFromJson(jsonString);

import 'dart:convert';

import 'package:tarouq/app/features/auth/models/token_model.dart';
import 'package:tarouq/core/database/models/user_model.dart';

AuthenticationModel registerModelFromJson(String str) =>
    AuthenticationModel.fromJson(json.decode(str));

class AuthenticationModel {
  final String message;
  final String success;
  final int statusCode;
  final AuthenticationModelData data;

  AuthenticationModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory AuthenticationModel.fromJson(Map<String, dynamic> json) =>
      AuthenticationModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: AuthenticationModelData.fromJson(json["data"]),
      );
}

class AuthenticationModelData {
  final UserModel user;
  final Token? token;

  AuthenticationModelData({
    required this.user,
    this.token,
  });

  factory AuthenticationModelData.fromJson(Map<String, dynamic> json) =>
      AuthenticationModelData(
        user: UserModel.fromJson(json["user"]),
        token: json['token'] != null ? Token.fromJson(json['token']) : null,
      );
}
