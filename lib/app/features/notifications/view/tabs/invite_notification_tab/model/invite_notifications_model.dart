// To parse this JSON data, do
//
//     final competitionListModel = competitionListModelFromJson(jsonString);

import 'dart:convert';

import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';

import '../../../../../group/models/group_model.dart';
import '../../../../../home/view/tabs/all_groups_tab/model/group_list_model.dart';

InvitesListModel competitionListModelFromJson(String str) =>
    InvitesListModel.fromJson(json.decode(str));

class InvitesListModel {
  final String message;
  final String success;
  final int statusCode;
  final InvitesListData data;

  InvitesListModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory InvitesListModel.fromJson(Map<String, dynamic> json) =>
      InvitesListModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: InvitesListData.fromJson(json["data"]),
      );
}

class InvitesListData {
  final int currentPage;
  final List<InviteModel> data;
  final List<Link> links;
  final int total;

  InvitesListData({
    required this.currentPage,
    required this.data,
    required this.links,
    required this.total,
  });

  factory InvitesListData.fromJson(Map<String, dynamic> json) =>
      InvitesListData(
        currentPage: json["current_page"],
        data: List<InviteModel>.from(
            json["data"].map((x) => InviteModel.fromJson(x))),
        links: List<Link>.from(json["links"].map((x) => Link.fromJson(x))),
        total: json["total"],
      );
}

class InviteModel {
  final int? id;
  final int? userId;
  final int? groupId;
  final GroupModel? group;
  final InvitedUserRole role;
  final DateTime? createdAt;
  FollowStatus status;

  InviteModel({
    this.id,
    this.userId,
    this.groupId,
    this.group,
    required this.role,
    this.createdAt,
    this.status = FollowStatus.pending,
  });

  factory InviteModel.fromJson(Map<String, dynamic> json) => InviteModel(
        id: json["id"],
        userId: json["user_id"],
        groupId: json["group_id"],
        group:
            json["group"] == null ? null : GroupModel.fromJson(json["group"]),
        role: InvitedUserRole.values.byName(json["role"]),
        createdAt: json["created_at"] == null
            ? null
            : DateTime.parse(json["created_at"]),
        status: FollowStatus.values.byName(json["status"]),
      );
}
