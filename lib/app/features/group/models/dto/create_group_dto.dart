// To parse this JSON data, do
//
//     final CreateGroupDto = CreateGroupDtoFromJson(jsonString);

import 'dart:convert';
import 'dart:io';

import 'package:tarouq/core/utils/app_enums.dart';

String createGroupDtoToJson(CreateGroupDto data) => json.encode(data.toJson());

class CreateGroupDto {
  String? name;
  GroupTypes? groupTypes;
  PoetCountSystem? poetCountSystem;
  File? image;

  /// 39a, editing a duel: drop its picture (`remove_image=1`). A new
  /// [image] in the same update wins.
  bool removeImage = false;
  int? backgroundId;
  int? themeId;

  /// Poet owners only: the owner takes a poet seat (server default true).
  /// Always stored false for a user owner.
  bool? ownerPerforms;

  CreateGroupDto({
    this.name,
    this.groupTypes,
    this.poetCountSystem,
    this.backgroundId,
    this.themeId,
    this.image,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (name != null) {
      data['name'] = name;
    }
    if (groupTypes != null) {
      data['type'] = groupTypes!.name;
    }
    if (poetCountSystem != null) {
      data['poet_count'] = poetCountSystem!.name;
    }
    if (backgroundId != null) {
      data['background_id'] = backgroundId;
    }
    if (ownerPerforms != null) {
      // 1/0: multipart sends every value as text.
      data['owner_performs'] = ownerPerforms! ? 1 : 0;
    }
    if (removeImage && image == null) {
      data['remove_image'] = 1;
    }
    // if (themeId != null) {
    //   data['theme_id'] = themeId;
    // }
    return data;
  }
}
