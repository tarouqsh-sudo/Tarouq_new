import 'package:tarouq/app/features/chats/models/chat_model.dart';

/// A page of `GET /api/chats` (the caller's own conversations, newest
/// activity first).
class ChatListModelData {
  final int? currentPage;
  final List<Chat> data;
  final int total;

  ChatListModelData({
    this.currentPage,
    required this.data,
    required this.total,
  });

  factory ChatListModelData.fromJson(Map<String, dynamic> json, ChatUser me) =>
      ChatListModelData(
        currentPage: int.tryParse(json["current_page"]?.toString() ?? ''),
        data: (json["data"] as List? ?? [])
            .map((x) => Chat.fromListItem(Map<String, dynamic>.from(x), me))
            .toList(),
        total: int.tryParse(json["total"]?.toString() ?? '') ?? 0,
      );
}
