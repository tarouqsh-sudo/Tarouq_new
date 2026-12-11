// To parse this JSON data, do
//
//     final postCommentsModel = postCommentsModelFromJson(jsonString);

import 'package:meta/meta.dart';
import 'dart:convert';

import '../../home/view/tabs/all_groups_tab/model/group_list_model.dart';


PostCommentsModel postCommentsModelFromJson(String str) =>
    PostCommentsModel.fromJson(json.decode(str));

class PostCommentsModel {
  final String message;
  final String success;
  final int statusCode;
  final PostCommentModelData data;

  PostCommentsModel({
    required this.message,
    required this.success,
    required this.statusCode,
    required this.data,
  });

  factory PostCommentsModel.fromJson(Map<String, dynamic> json) =>
      PostCommentsModel(
        message: json["message"],
        success: json["success"],
        statusCode: json["status_code"],
        data: PostCommentModelData.fromJson(json["data"]),
      );
}

class PostCommentModelData {
  final int currentPage;
  final List<CommentData> data;
  final String firstPageUrl;

  final int lastPage;
  final String lastPageUrl;
  final List<Link> links;
  final dynamic nextPageUrl;
  final String path;
  final int perPage;

  final int total;

  PostCommentModelData({
    required this.currentPage,
    required this.data,
    required this.firstPageUrl,
    required this.lastPage,
    required this.lastPageUrl,
    required this.links,
    required this.nextPageUrl,
    required this.path,
    required this.perPage,
    required this.total,
  });

  factory PostCommentModelData.fromJson(Map<String, dynamic> json) =>
      PostCommentModelData(
        currentPage: json["current_page"],
        data: List<CommentData>.from(
            json["data"].map((x) => CommentData.fromJson(x))),
        firstPageUrl: json["first_page_url"],
        lastPage: json["last_page"],
        lastPageUrl: json["last_page_url"],
        links: List<Link>.from(json["links"].map((x) => Link.fromJson(x))),
        nextPageUrl: json["next_page_url"],
        path: json["path"],
        perPage: json["per_page"],
        total: json["total"],
      );
}

class CommentData {
  final int id;
  final dynamic parentId;
  final int postId;
  final String content;
  final int userId;
  final dynamic userName;
  final dynamic userImage;
  bool likeStatus;
  int likeCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  CommentData({
    required this.id,
    this.parentId,
    required this.postId,
    required this.content,
    required this.userId,
    required this.userName,
    required this.userImage,
    required this.likeStatus,
    required this.likeCount,
    required this.createdAt,
    required this.updatedAt,
  });
  factory CommentData.fromJson(Map<String, dynamic> json) => CommentData(
        id: json["id"],
        parentId: json["parent_id"],
        postId: json["post_id"],
        content: json["content"],
        userId: json["user_id"],
        // 39a: the commenter is a `user` block.
        userName: json["user"]?["name"] ?? json["user_name"],
        userImage: json["user"]?["image"] ?? json["user_image"],
        likeStatus: json["like_status"],
        likeCount: json["like_count"],
        createdAt: DateTime.parse(json["created_at"]),
        updatedAt: DateTime.parse(json["updated_at"]),
      );
}
