/// 41a: an admin blocked the account from the whole app.
///
/// REST (Node and Laravel) answers 403 `{ errors: ["account_blocked"],
/// data: { reason } }`; the socket says `account_blocked` with a `reason`.
/// The reason may be missing.
class AccountBlock {
  const AccountBlock(this.reason);

  /// Why the account was blocked, when the admin gave a reason.
  final String? reason;

  /// The block a REST error body describes, or null for any other answer.
  static AccountBlock? fromBody(Object? body) {
    if (body is! Map) return null;
    final errors = body['errors'];
    final codes = errors is List
        ? errors.map((e) => e.toString())
        : const Iterable<String>.empty();
    if (!codes.contains('account_blocked')) return null;
    final data = body['data'];
    return AccountBlock(cleanReason(data is Map ? data['reason'] : null));
  }

  /// [value] as a reason, or null when there is none.
  static String? cleanReason(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty || text == 'null' ? null : text;
  }
}
