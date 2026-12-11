// To parse this JSON data, do
//
//     final blogsListModel = blogsListModelFromJson(jsonString);

import 'dart:convert';

import 'package:tarouq/app/features/post/model/post_model.dart';

PostsListModel blogsListModelFromJson(String str) =>
    PostsListModel.fromJson(json.decode(str));

class PostsListModel {
  final String message;
  final String success;
  final int statusCode;
  final PostListData data;

  PostsListModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory PostsListModel.fromJson(Map<String, dynamic> json) => PostsListModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: PostListData.fromJson(json["data"]),
      );
}

class PostListData {
  final int currentPage;
  final List<PostModel> data;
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

  PostListData({
    required this.currentPage,
    required this.data,
    this.firstPageUrl,
    this.from,
    required this.lastPage,
    this.lastPageUrl,
    this.links,
    this.nextPageUrl,
    this.path,
    this.perPage,
    this.prevPageUrl,
    this.to,
    required this.total,
  });

  factory PostListData.fromJson(Map<String, dynamic> json) => PostListData(
        currentPage: json["current_page"],
        data: List<PostModel>.from(
            json["data"].map((x) => PostModel.fromJson(x))),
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
