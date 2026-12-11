// To parse this JSON data, do
//
//     final userGiftsModel = userGiftsModelFromJson(jsonString);

import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/model/group_list_model.dart';
import 'dart:convert';

import 'package:tarouq/core/database/models/user_model.dart';

UserGiftsModel userGiftsModelFromJson(String str) =>
    UserGiftsModel.fromJson(json.decode(str));

class UserGiftsModel {
  final String message;
  final String success;
  final int statusCode;
  final UserGiftModelData data;

  UserGiftsModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory UserGiftsModel.fromJson(Map<String, dynamic> json) => UserGiftsModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: UserGiftModelData.fromJson(json["data"]),
      );
}

class UserGiftModelData {
  final int currentPage;
  final List<RecievedGiftInfo> data;
  final List<Link> links;
  final int total;

  UserGiftModelData({
    required this.currentPage,
    required this.data,
    required this.links,
    required this.total,
  });

  factory UserGiftModelData.fromJson(Map<String, dynamic> json) =>
      UserGiftModelData(
        currentPage: json["current_page"],
        data: List<RecievedGiftInfo>.from(
            json["data"].map((x) => RecievedGiftInfo.fromJson(x))),
        links: List<Link>.from(json["links"].map((x) => Link.fromJson(x))),
        total: json["total"],
      );
}

class RecievedGiftInfo {
  final int id;
  final UserModel fromUser;
  final Gift gift;
  final int diamond;
  final String sentAt;

  RecievedGiftInfo({
    required this.id,
    required this.fromUser,
    required this.gift,
    required this.diamond,
    required this.sentAt,
  });

  factory RecievedGiftInfo.fromJson(Map<String, dynamic> json) =>
      RecievedGiftInfo(
        id: json["id"],
        fromUser: UserModel.fromJson(json["fromUser"]),
        gift: Gift.fromJson(json["gift"]),
        diamond: json["diamond"],
        sentAt: json["sent_at"],
      );
}
