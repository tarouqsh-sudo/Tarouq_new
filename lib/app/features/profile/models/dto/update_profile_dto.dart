// To parse this JSON data, do
//
//     final updateProfileDto = updateProfileDtoFromJson(jsonString);

import 'dart:convert';
import 'dart:io';

import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/date_util.dart';

String updateProfileDtoToJson(UpdateProfileDto data) =>
    json.encode(data.toJson());

class UpdateProfileDto {
  String? name;

  /// Optional @handle; left out of the body when null.
  String? username;

  /// The server resets the language to `en` when it's missing, so the
  /// current one is sent with every update.
  String? language;
  String? phoneCode;
  String? phone;
  AccountRole? accountRole;
  List<int>? poetSpecializationId;
  String? address;
  DateTime? birthDate;
  String? biography;
  String? literaryTitle;
  File? image;

  /// 39a: drop the current picture (`remove_image=1`). A new [image] in
  /// the same update wins.
  bool removeImage = false;

  UpdateProfileDto({
    this.name,
    this.username,
    this.phoneCode,
    this.phone,
    this.accountRole,
    this.literaryTitle,
    this.address,
    this.birthDate,
    this.biography,
    this.poetSpecializationId,
    this.image,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (name != null) {
      data['name'] = name;
    }
    if (username != null) {
      data['username'] = username;
    }
    if (language != null) {
      data['language'] = language;
    }
    if (phone != null) {
      data['phone'] = phone;
    }

    if (phoneCode != null) {
      data['phone_code'] = phoneCode;
    }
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
    if (removeImage && image == null) {
      data['remove_image'] = 1;
    }
    return data;
  }
}
