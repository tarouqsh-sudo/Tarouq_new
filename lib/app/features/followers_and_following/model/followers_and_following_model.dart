import 'dart:convert';

import 'package:tarouq/app/features/home/view/tabs/posts_tab/model/post_list_model.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/date_util.dart';
// To parse this JSON data, do
//
//     final followersAndFollowingModel = followersAndFollowingModelFromJson(jsonString);

FollowersAndFollowingModel followersAndFollowingModelFromJson(String str) =>
    FollowersAndFollowingModel.fromJson(json.decode(str));

class FollowersAndFollowingModel {
  final String message;
  final String success;
  final int statusCode;
  final FollowersAndFollowingModelData data;

  FollowersAndFollowingModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory FollowersAndFollowingModel.fromJson(Map<String, dynamic> json) =>
      FollowersAndFollowingModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: FollowersAndFollowingModelData.fromJson(json["data"]),
      );
}

class FollowersAndFollowingModelData {
  final int currentPage;
  final List<FollowingDetail> data;
  final String lastPageUrl;
  final List<Link> links;
  final int total;

  FollowersAndFollowingModelData(
      {required this.currentPage,
      required this.data,
      required this.lastPageUrl,
      required this.links,
      required this.total});

  factory FollowersAndFollowingModelData.fromJson(Map<String, dynamic> json) =>
      FollowersAndFollowingModelData(
        currentPage: json["current_page"],
        data: List<FollowingDetail>.from(
            json["data"].map((x) => FollowingDetail.fromJson(x))),
        lastPageUrl: json["last_page_url"],
        links: List<Link>.from(json["links"].map((x) => Link.fromJson(x))),
        total: json["total"],
      );
}

class FollowingDetail {
  final int id;
  FollowStatus status;
  final FollowUserInfo user;
  final DateTime createdAt;

  FollowingDetail({
    required this.id,
    required this.status,
    required this.user,
    required this.createdAt,
  });

  factory FollowingDetail.fromJson(Map<String, dynamic> json) =>
      FollowingDetail(
        id: json["id"],
        status: FollowStatus.values.byName(json["status"]),
        user: FollowUserInfo.fromJson(json["user"]),
        // Zoneless UTC (`YYYY-MM-DD HH:mm:ss`), so "time ago" is right.
        createdAt: parseServerUtc(json["created_at"]?.toString()) ??
            DateTime.parse(json["created_at"]),
      );
}

class FollowUserInfo {
  final int id;
  final String name;
  final String? username;
  final String? image;

  /// Online now (REST); the presence socket updates it.
  final bool? isOnline;

  FollowUserInfo({
    required this.id,
    required this.name,
    this.username,
    this.image,
    this.isOnline,
  });

  factory FollowUserInfo.fromJson(Map<String, dynamic> json) => FollowUserInfo(
        id: json["id"],
        name: json["name"],
        username: (json["username"]?.toString().isNotEmpty ?? false)
            ? json["username"].toString()
            : null,
        image: json["image"],
        isOnline: json["is_online"] is bool ? json["is_online"] : null,
      );
}
