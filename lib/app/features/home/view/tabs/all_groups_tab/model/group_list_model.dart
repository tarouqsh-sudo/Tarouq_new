// To parse this JSON data, do
//
//     final competitionListModel = competitionListModelFromJson(jsonString);

import 'dart:convert';

import '../../../../../group/models/group_model.dart';

GroupListModel competitionListModelFromJson(String str) =>
    GroupListModel.fromJson(json.decode(str));

class GroupListModel {
  final String message;
  final String success;
  final int statusCode;
  final GroupListData data;

  GroupListModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory GroupListModel.fromJson(Map<String, dynamic> json) => GroupListModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: GroupListData.fromJson(json["data"]),
      );
}

class GroupListData {
  final int currentPage;
  final List<GroupModel> data;
  final List<Link> links;
  final int total;

  GroupListData({
    required this.currentPage,
    required this.data,
    required this.links,
    required this.total,
  });

  factory GroupListData.fromJson(Map<String, dynamic> json) => GroupListData(
        currentPage: json["current_page"],
        data: List<GroupModel>.from(
            json["data"].map((x) => GroupModel.fromJson(x))),
        links: List<Link>.from(json["links"].map((x) => Link.fromJson(x))),
        total: json["total"],
      );
}

// class Theme {
//   final int id;
//   final String name;
//   final String phoneCode;
//   final String phone;
//   final String language;
//   final dynamic image;
//   final String accountRole;
//   final String accountStatus;
//   final dynamic verifiedAt;
//   final String loginProvider;

//   Theme({
//     required this.id,
//     required this.name,
//     required this.phoneCode,
//     required this.phone,
//     required this.language,
//     required this.image,
//     required this.accountRole,
//     required this.accountStatus,
//     required this.verifiedAt,
//     required this.loginProvider,
//   });

//   factory Theme.fromJson(Map<String, dynamic> json) => Theme(
//         id: json["id"],
//         name: json["name"],
//         phoneCode: json["phone_code"],
//         phone: json["phone"],
//         language: json["language"],
//         image: json["image"],
//         accountRole: json["account_role"],
//         accountStatus: json["account_status"],
//         verifiedAt: json["verified_at"],
//         loginProvider: json["login_provider"],
//       );
// }

class Link {
  final String? url;
  final String label;
  final bool active;

  Link({
    this.url,
    required this.label,
    required this.active,
  });

  factory Link.fromJson(Map<String, dynamic> json) => Link(
        url: json["url"],
        label: json["label"],
        active: json["active"],
      );
}
