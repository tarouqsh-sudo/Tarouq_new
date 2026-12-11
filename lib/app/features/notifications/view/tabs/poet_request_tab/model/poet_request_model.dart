// To parse this JSON data, do
//
//     final poetRequestListModel = poetRequestListModelFromJson(jsonString);

import 'dart:convert';

import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';

import '../../../../../group/models/group_model.dart';
import '../../../../../home/view/tabs/all_groups_tab/model/group_list_model.dart';

PoetRequestListModel poetRequestListModelFromJson(String str) =>
    PoetRequestListModel.fromJson(json.decode(str));

class PoetRequestListModel {
  final String message;
  final String success;
  final int statusCode;
  final PoetRequestListData data;

  PoetRequestListModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory PoetRequestListModel.fromJson(Map<String, dynamic> json) =>
      PoetRequestListModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: PoetRequestListData.fromJson(json["data"]),
      );
}

class PoetRequestListData {
  final int currentPage;
  final List<PoetRequestModel> data;
  final List<Link> links;
  final int total;

  PoetRequestListData({
    required this.currentPage,
    required this.data,
    required this.links,
    required this.total,
  });

  factory PoetRequestListData.fromJson(Map<String, dynamic> json) =>
      PoetRequestListData(
        currentPage: json["current_page"],
        data: List<PoetRequestModel>.from(
            json["data"].map((x) => PoetRequestModel.fromJson(x))),
        links: List<Link>.from(json["links"].map((x) => Link.fromJson(x))),
        total: json["total"],
      );
}

class PoetRequestModel {
  final int? id;
  final int? userId;
  final String? userName;
  final String? userImage;
  final int? groupId;
  final GroupModel? group;
  final UserModel? user;
  final InvitedUserRole role;
  final DateTime? createdAt;
  FollowStatus status;

  PoetRequestModel({
    this.id,
    this.userId,
    this.userName,
    this.userImage,
    this.groupId,
    this.group,
    this.user,
    required this.role,
    this.createdAt,
    this.status = FollowStatus.pending,
  });

  factory PoetRequestModel.fromJson(Map<String, dynamic> json) =>
      PoetRequestModel(
        id: json["id"],
        userId: json["user_id"],
        // 39a: Laravel sends the person as `user` (the UI reads that).
        userName: json["user"]?["name"] ?? json["user_name"],
        userImage: json["user"]?["image"] ?? json["user_image"],
        groupId: json["group_id"],
        group:
            json["group"] == null ? null : GroupModel.fromJson(json["group"]),
        user: json["user"] == null ? null : UserModel.fromJson(json["user"]),
        role: InvitedUserRole.values.byName(json["role"]),
        createdAt: json["created_at"] == null
            ? null
            : DateTime.parse(json["created_at"]),
        status: FollowStatus.values.byName(json["status"]),
      );
}
