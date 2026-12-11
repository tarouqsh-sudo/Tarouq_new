import 'dart:convert';

import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/model/group_list_model.dart';

PackagesModel packagesModelFromJson(String str) =>
    PackagesModel.fromJson(json.decode(str));

class PackagesModel {
  final String message;
  final String success;
  final int statusCode;
  final PackagesListData data;

  PackagesModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory PackagesModel.fromJson(Map<String, dynamic> json) => PackagesModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: PackagesListData.fromJson(json["data"]),
      );
}

class PackagesListData {
  final int currentPage;
  final List<PackageModel> data;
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

  PackagesListData({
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

  factory PackagesListData.fromJson(Map<String, dynamic> json) =>
      PackagesListData(
        currentPage: json["current_page"],
        data: List<PackageModel>.from(
            json["data"].map((x) => PackageModel.fromJson(x))),
        firstPageUrl: json["first_page_url"],
        from: json["from"],
        lastPage: json["last_page"],
        lastPageUrl: json["last_page_url"],
        links: json["links"] == null
            ? []
            : List<Link>.from(json["links"].map((x) => Link.fromJson(x))),
        nextPageUrl: json["next_page_url"],
        path: json["path"],
        perPage: json["per_page"],
        prevPageUrl: json["prev_page_url"],
        to: json["to"],
        total: json["total"],
      );
}

class PackageModel {
  final int id;
  final String name;
  final int diamonds;
  final double price;

  PackageModel({
    required this.id,
    required this.name,
    required this.diamonds,
    required this.price,
  });

  factory PackageModel.fromJson(Map<String, dynamic> json) => PackageModel(
        id: json["id"],
        name: json["name"],
        diamonds: json["diamonds"],
        price: double.parse(json["price"]),
      );
}
