// To parse this JSON data, do
//
//     final registerDto = registerDtoFromJson(jsonString);

import 'dart:convert';

import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/date_util.dart';

String registerDtoToJson(RegisterDto data) => json.encode(data.toJson());

class RegisterDto {
  String? name;

  /// Optional @handle; left out of the body when null.
  String? username;
  String? phoneCode;
  String? phone;
  String? password;
  AccountRole? accountRole;
  String? passwordConfirmation;
  String? fcmToken;
  List<int>? poetSpecializationId;
  String? address;
  DateTime? birthDate;
  String? biography;
  String? literaryTitle;

  RegisterDto({
    this.name,
    this.username,
    this.phoneCode,
    this.phone,
    this.password,
    this.passwordConfirmation,
    this.fcmToken,
    this.accountRole,
    this.literaryTitle,
    this.address,
    this.birthDate,
    this.biography,
    this.poetSpecializationId,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['name'] = name;
    if (username != null) {
      data['username'] = username;
    }
    data['phone'] = phone;
    data['phone_code'] = phoneCode;
    data['password'] = password;
    data['password_confirmation'] = passwordConfirmation;
    data['fcm_token'] = fcmToken;
    data['account_role'] = accountRole!.name;
    if (literaryTitle != null) {
      data['literary_title'] = literaryTitle;
    }
    if (biography != null) {
      data['biography'] = biography;
    }
    if (biography != null) {
      data['biography'] = biography;
    }
    if (birthDate != null) {
      data['birth_date'] = convertSimpleFormat(birthDate!);
    }
    if (poetSpecializationId != null) {
      data['poet_specialization_id'] = poetSpecializationId;
    }
    if (address != null) {
      data['address'] = address;
    }
    return data;
  }
}
