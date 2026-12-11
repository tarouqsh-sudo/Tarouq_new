/// Someone a duel's host blocked (41b): `GET /groups/{id}/blocks` items,
/// `{ user: { id, name, username, image }, blocked_by: { id, name },
/// created_at }`.
class GroupBlock {
  const GroupBlock({
    required this.userId,
    required this.name,
    this.username,
    this.image,
    this.blockedByName,
    this.createdAt,
  });

  final int userId;
  final String name;
  final String? username;
  final String? image;

  /// The host who blocked them.
  final String? blockedByName;
  final DateTime? createdAt;

  factory GroupBlock.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'])
        : const <String, dynamic>{};
    final by = json['blocked_by'] is Map
        ? Map<String, dynamic>.from(json['blocked_by'])
        : const <String, dynamic>{};
    return GroupBlock(
      userId: int.tryParse(user['id']?.toString() ?? '') ?? 0,
      name: user['name']?.toString() ?? '',
      username: user['username']?.toString(),
      image: user['image']?.toString(),
      blockedByName: by['name']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}
