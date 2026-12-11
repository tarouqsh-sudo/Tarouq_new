import 'package:tarouq/app/features/gifts/model/gift_event.dart';

class Comment {
  /// The server's id; empty for a comment still being sent.
  final String id;
  final String userName;
  final int userId;
  final String userImage;
  final String comment;
  final String groupId;
  final DateTime? createdAt;

  /// 47a/50a: 'text' (typed, and every comment from before 47a), 'flash'
  /// (a flash voice someone sent) or 'gift' (a gift someone sent; the
  /// server adds the line, even while comments are off).
  final String type;

  /// The flash's title, for a 'flash' line.
  final String? flashName;

  /// A 'gift' line: the gift's name, and who got it, as they were when it
  /// was sent.
  final String? giftName;
  final GiftPerson? receiver;

  Comment({
    this.id = '',
    required this.userId,
    required this.userName,
    required this.userImage,
    required this.comment,
    required this.groupId,
    this.createdAt,
    this.type = 'text',
    this.flashName,
    this.giftName,
    this.receiver,
  });

  bool get isPending => id.isEmpty;

  bool get isFlash => type == 'flash';

  bool get isGift => type == 'gift';

  /// A flash or a gift: a line about something sent, in the accent style.
  bool get isEvent => isFlash || isGift;

  /// A gift line's words before the receiver's name: "أرسل 🎁 <gift> إلى ".
  String get giftLead => 'أرسل 🎁 ${giftName ?? comment} إلى ';

  /// What the row shows: a flash line reads "أرسل ⚡ <title>", a gift line
  /// "أرسل 🎁 <gift> إلى <receiver>" (their `comment` holds the name only).
  String get displayText => switch (type) {
        'flash' => 'أرسل ⚡ ${flashName ?? comment}',
        'gift' => '$giftLead${receiver?.display ?? ''}',
        _ => comment,
      };

  /// This comment after its author's `user:updated` (39a): the new name
  /// and picture ('' for none).
  Comment withAuthor({required String name, String? image}) => Comment(
        id: id,
        userId: userId,
        userName: name,
        userImage: image ?? '',
        comment: comment,
        groupId: groupId,
        createdAt: createdAt,
        type: type,
        flashName: flashName,
        giftName: giftName,
        receiver: receiver,
      );

  /// `{ _id, groupId, comment, createdAt, user, type, flash?, gift?,
  /// receiver? }` where `user` is the
  /// server's user block (the author is always the token owner). `user` is
  /// null on old comments damaged by a server bug.
  factory Comment.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map ? Map<String, dynamic>.from(json['user']) : null;
    return Comment(
      id: json['_id']?.toString() ?? '',
      userName: user == null
          ? 'مستخدم غير معروف'
          : (user['name']?.toString() ?? ''),
      userId: int.tryParse(user?['id']?.toString() ?? '') ?? 0,
      userImage: user?['image']?.toString() ?? '',
      comment: json['comment']?.toString() ?? '',
      groupId: json['groupId']?.toString() ?? '',
      createdAt: DateTime.tryParse(json["createdAt"]?.toString() ?? ''),
      type: const {'flash', 'gift'}.contains(json['type']?.toString())
          ? json['type'].toString()
          : 'text',
      flashName:
          json['flash'] is Map ? json['flash']['name']?.toString() : null,
      giftName: json['gift'] is Map ? json['gift']['name']?.toString() : null,
      receiver: json['receiver'] is Map
          ? GiftPerson.fromJson(Map<String, dynamic>.from(json['receiver']))
          : null,
    );
  }
}

class CommentListModel {
  final String message;
  final int statusCode;
  final CommentListData data;

  CommentListModel({
    required this.message,
    required this.statusCode,
    required this.data,
  });

  factory CommentListModel.fromJson(Map<String, dynamic> json) =>
      CommentListModel(
        message: json["message"],
        statusCode: json["status_code"],
        data: CommentListData.fromJson(json["data"]),
      );
}

class CommentListData {
  final int currentPage;
  final List<Comment> data;
  final int total;

  CommentListData({
    required this.currentPage,
    required this.data,
    required this.total,
  });

  factory CommentListData.fromJson(Map<String, dynamic> json) =>
      CommentListData(
        currentPage: json["current_page"],
        data: List<Comment>.from(json["data"].map((x) => Comment.fromJson(x))),
        total: json["total"],
      );
}
