// To parse this JSON data, do
//
//     final usersListModel = usersListModelFromJson(jsonString);

import 'dart:convert';
import 'package:tarouq/core/database/models/user_model.dart';

import '../../home/view/tabs/all_groups_tab/model/group_list_model.dart';

UsersListModel usersListModelFromJson(String str) =>
    UsersListModel.fromJson(json.decode(str));

class UsersListModel {
  final String message;
  final String success;
  final int statusCode;
  final UsersListData data;

  UsersListModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory UsersListModel.fromJson(Map<String, dynamic> json) => UsersListModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: UsersListData.fromJson(json["data"]),
      );
}

class UsersListData {
  final int currentPage;
  final List<UserModel> data;
  final String? firstPageUrl;
  final int? from;
  final int? lastPage;
  final String? lastPageUrl;
  final List<Link>? links;
  final dynamic nextPageUrl;
  final String? path;
  final int? perPage;
  final dynamic prevPageUrl;
  final int? to;
  final int total;

  UsersListData({
    required this.currentPage,
    required this.data,
    this.firstPageUrl,
    this.from,
    this.lastPage,
    this.lastPageUrl,
    this.links,
    this.nextPageUrl,
    this.path,
    this.perPage,
    this.prevPageUrl,
    this.to,
    required this.total,
  });

  factory UsersListData.fromJson(Map<String, dynamic> json) => UsersListData(
        currentPage: json["current_page"],
        data: List<UserModel>.from(
            json["data"].map((x) => UserModel.fromJson(x))),
        firstPageUrl: json["first_page_url"],
        from: json["from"],
        lastPage: json["last_page"],
        lastPageUrl: json["last_page_url"],
        links: List<Link>.from(json["links"].map((x) => Link.fromJson(x))),
        nextPageUrl: json["next_page_url"],
        path: json["path"],
        perPage: json["per_page"],
        prevPageUrl: json["prev_page_url"],
        to: json["to"],
        total: json["total"],
      );
}
