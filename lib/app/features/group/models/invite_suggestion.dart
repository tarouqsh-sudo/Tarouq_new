/// A user offered while the owner or a manager types on the invite sheet
/// (35). [inviteState] is for the role that was searched: null (can be
/// invited), `invited` (a pending invitation or join request for that
/// role) or `member` (already in the group, in any role).
class InviteSuggestion {
  final int id;
  final String name;
  final String? username;
  final String? image;
  final String? accountRole;
  final String? inviteState;

  const InviteSuggestion({
    required this.id,
    required this.name,
    this.username,
    this.image,
    this.accountRole,
    this.inviteState,
  });

  /// Null doesn't promise the invite works: poet seats can be full.
  bool get canInvite => inviteState == null;

  InviteSuggestion invited() => InviteSuggestion(
        id: id,
        name: name,
        username: username,
        image: image,
        accountRole: accountRole,
        inviteState: 'invited',
      );

  factory InviteSuggestion.fromJson(Map<String, dynamic> json) =>
      InviteSuggestion(
        id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
        name: json['name']?.toString() ?? '',
        username: json['username']?.toString(),
        image: json['image']?.toString(),
        accountRole: json['account_role']?.toString(),
        inviteState: json['invite_state']?.toString(),
      );
}
