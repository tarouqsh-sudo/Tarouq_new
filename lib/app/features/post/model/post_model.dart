import 'package:tarouq/core/utils/app_enums.dart';

class PostModel {
  final int id;
  final String media;
  final dynamic thumbnail;
  final BlogModelMediaType mediaType;
  final String? content;
  final int userId;
  bool? likeStatus;
  int likeCount;
  int commentsCount;
  final String? userImage;
  final String userName;
  final int visitors;
  final bool? isPublic;

  PostModel(
      {required this.id,
      required this.media,
      required this.thumbnail,
      required this.mediaType,
      this.content,
      required this.userId,
      this.likeStatus,
      required this.likeCount,
      this.userImage,
      required this.userName,
      required this.commentsCount,
      required this.visitors,
      this.isPublic = false});

  factory PostModel.fromJson(Map<String, dynamic> json) => PostModel(
      id: json["id"],
      media: json["media"],
      thumbnail: json["thumbnail"],
      mediaType: BlogModelMediaType.values.byName(json["media_type"]),
      content: json["content"],
      userId: json["user_id"],
      likeStatus: json["like_status"],
      likeCount: json['like_count'],
      // 39a: the author is a `user` block (`user_name` / `user_image` are
      // gone).
      userImage: json['user']?['image'] ?? json['user_image'],
      userName: (json['user']?['name'] ?? json['user_name'] ?? '').toString(),
      commentsCount: json['comments_count'] ?? 0,
      visitors: json['visitors'] ?? 0,
      isPublic: json['is_public']);
}
