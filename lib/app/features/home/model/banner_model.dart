// To parse this JSON data, do
//
//     final bannerModel = bannerModelFromJson(jsonString);

import 'package:meta/meta.dart';
import 'dart:convert';

BannerModel bannerModelFromJson(String str) =>
    BannerModel.fromJson(json.decode(str));

String bannerModelToJson(BannerModel data) => json.encode(data.toJson());

class BannerModel {
  final String message;
  final String success;
  final int statusCode;
  final List<BannerModelData> data;

  BannerModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory BannerModel.fromJson(Map<String, dynamic> json) => BannerModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: List<BannerModelData>.from(
            json["data"].map((x) => BannerModelData.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "message": message,
        "success": success,
        "status_code": statusCode,
        "data": List<dynamic>.from(data.map((x) => x.toJson())),
      };
}

class BannerModelData {
  final int id;
  final String media;
  final String mediaType;
  final int isActive;

  BannerModelData({
    required this.id,
    required this.media,
    required this.mediaType,
    required this.isActive,
  });

  factory BannerModelData.fromJson(Map<String, dynamic> json) =>
      BannerModelData(
        id: json["id"],
        media: json["media"],
        mediaType: json["media_type"],
        isActive: json["is_active"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "media": media,
        "media_type": mediaType,
        "is_active": isActive,
      };
}
