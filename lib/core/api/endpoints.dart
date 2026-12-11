class Endpoints {
  // Hosts. Defaults are tarouq.com's servers; override per build with
  // --dart-define=LARAVEL_URL=... --dart-define=NODE_URL=...
  static const String laravelUrl = String.fromEnvironment('LARAVEL_URL',
      defaultValue: 'https://tarouq.com');

  /// Node: the one realtime socket (chat, duels, presence, comments, pool)
  /// and its REST routes (/api/chats, /api/groups, /api/comments, /api/pool).
  static const String socketUrl = String.fromEnvironment('NODE_URL',
      defaultValue: 'https://realtime.tarouq.com');

  //BaseURL
  static const String baseUrl = '$laravelUrl/api/v1';
  static const String chatSocketUrl = socketUrl;

  //Config
  static const config = "$baseUrl/config";

  //Auth
  static const register = "$baseUrl/register";
  static const login = "$baseUrl/login";
  static const twitterLogin = "$baseUrl/login/twitter";
  static const logout = "$baseUrl/logout";
  static const sendCode = "$baseUrl/send-code";
  static const checkCode = "$baseUrl/check-code";
  static const changePassword = "$baseUrl/change-password";
  static const resendCode = "$baseUrl/confirmation-code/resend";
  /// Deletes only the caller's own account (any user_id is ignored).
  static const deleteAccount = "$baseUrl/account";

  //Home
  // live_first=1: live groups first (then open, then finished pool duels),
  // in the same paginated list.
  static String competitionList(
          {String? type,
          required int? page,
          int? limit = 10,
          String? search}) =>
      "$baseUrl/groups?type=$type&page=$page&limit=$limit&live_first=1&search=${Uri.encodeQueryComponent(search ?? "null")}";

  static String myGroups(
          {String? type,
          required int? page,
          int? limit = 10,
          String? search}) =>
      "$baseUrl/groups/me/owned?type=$type&page=$page&limit=$limit&live_first=1&search=${Uri.encodeQueryComponent(search ?? "null")}";

  static const String banner = "$baseUrl/banners";

  //Poets
  static String poetsList(
          {required int? page, int? limit = 10, String? search}) =>
      "$baseUrl/users?account_role=poet&page=$page&limit=$limit&search=${Uri.encodeQueryComponent(search ?? "null")}";

  static String usernameAvailable(String username) =>
      "$baseUrl/users/username-available?username=${Uri.encodeQueryComponent(username)}";

  //Profile
  static String profile(int? userId) => "$baseUrl/profile?user_id=$userId";
  static const String updatePasswordProfile = "$baseUrl/update-password";
  static const String updateProfile = "$baseUrl/profile/update";
  static const String switchRole = "$baseUrl/profile/switch-role";

  //Posts
  static String postsList({required int? page, int? limit = 10}) =>
      "$baseUrl/posts?page=$page";

  static String personalPosts(
          {required int? page, int? limit = 10, int? uid}) =>
      "$baseUrl/personal-posts?page=$page&user_id=$uid";

  static String post({int? postId}) =>
      postId == null ? "$baseUrl/posts" : "$baseUrl/posts/$postId";

  static String likeOnPost(int? postId) => "$baseUrl/likes/posts/$postId";

  static String likeOnComment(int? postId) => "$baseUrl/likes/comments/$postId";

  static String addCommentOnPost(int? commentId) => "$baseUrl/post-comments";

  static String deleteCommentOnPost(int? commentId) =>
      "$baseUrl/post-comments/$commentId";

  static String postComments(
          {required int? page, int? limit = 10, required postId}) =>
      "$baseUrl/post-comments?post_id=$postId&page=$page&limit=$limit";

  //Notifications
  /// [type] filters the list, e.g. `broadcast` for the System tab (44a).
  static String notifications(
          {required int? page, int limit = 20, String? type}) =>
      "$baseUrl/notifications?page=$page&limit=$limit"
      "${type == null ? '' : '&type=$type'}";
  static const String notificationsUnreadCount =
      "$baseUrl/notifications/unread-count";

  /// Body `{ ids: [...] }`, or no body to mark everything read.
  static const String notificationsRead = "$baseUrl/notifications/read";

  //Themes
  static const String themeDetail = "$baseUrl/themes/details";
  static const String switchToPaidTheme = "$baseUrl/switch-to-paid-theme";

  //Followers And Following
  static String getFollowers(
          {required int? page,
          int? limit = 10,
          String? type = 'all',
          int? uid}) =>
      "$baseUrl/followers?type=$type&page=$page&limit=$limit&user_id=$uid";
  static String getFollowing(
          {required int? page,
          int? limit = 10,
          int? uid,
          String? type = 'all'}) =>
      "$baseUrl/following?type=$type&page=$page&limit=$limit&user_id=$uid";

  static String follow(int userId) => "$baseUrl/follow/$userId";
  static String unfollow(int userId) => "$baseUrl/unfollow/$userId";

  static const String acceptOrReject = "$baseUrl/accepted-Rejected";

  static String visitApi(int postId) => "$baseUrl/posts/$postId/visit";

  //Groups
  static const String createGroup = "$baseUrl/groups";
  static String updateGroup(int groupId) => "$baseUrl/groups/$groupId";
  static String groupDetail(int groupId) => "$baseUrl/groups/details/$groupId";

  /// 41b: who a duel's hosts blocked (GET), block someone (POST
  /// `{ user_id }`), unblock them (DELETE …/{userId}).
  static String groupBlocks(int groupId) => "$baseUrl/groups/$groupId/blocks";
  static String groupBlock(int groupId, int userId) =>
      "$baseUrl/groups/$groupId/blocks/$userId";
  static String toggleGroupFavorite(int? groupId) =>
      "$baseUrl/favorite/groups/$groupId";

  static const String joinGroup = "$baseUrl/groups/join";
  static const String leaveGroup = "$baseUrl/groups/leave";

  static String sendFlash(int? flashId) => "$baseUrl/flashs/send/$flashId";
  //Withdrawal
  static const String withdrawalMethods = "$baseUrl/withdrawal-methods";
  static const String requestWithdrawal = "$baseUrl/withdraw";

  /// POST. Only the caller's own requests.
  static const String myWithdrawals = "$baseUrl/withdraw/withdraws";

  //Packages
  static String packages({required int? page, int? limit = 10}) =>
      "$baseUrl/packages?page=$page&limit=$limit";
  static const String buyPackage = "$baseUrl/packages/purchase";
  //TODO: change it when network return
  static String getPackagePaymentIntent(int packageId) =>
      "$baseUrl/packages/intent?package_id=$packageId";
  static const String verifyIosPackagePurchase =
      "$baseUrl/packages/verify";

  //Gifts
  static String receivedGifts({required int? page, int? limit = 10}) =>
      "$baseUrl/gifts/user?page=$page&limit=$limit";
  static const String sendGift = "$baseUrl/gifts/send";

  //Subscriptions
  static const String plans = "$baseUrl/subscriptions/plans";
  // static String getIntent(int subscriptionId) =>
  //     "$baseUrl/subscriptions/intent-for-subscription?subscription_id=$subscriptionId";
  // static const String subscribe = "$baseUrl/subscriptions/subscribe";
  static const String subscriptionInit = "$baseUrl/subscriptions/init";
  static const String subscriptionExecute = "$baseUrl/subscriptions/execute";
  static const String subscriptionCheck = "$baseUrl/subscriptions/check";
  static const String subscriptionCancel = "$baseUrl/subscriptions/cancel";

  //Managing Group Invitations
  static const String invite = "$baseUrl/groups/invite/member";

  /// 35: up to [limit] users matching [q] (id, username or name) for the
  /// owner or a manager typing on the invite sheet, each with its
  /// `invite_state` for [role] (`user`, `poet` or `manager`).
  static String inviteSuggestions(
          {required int groupId,
          required String q,
          required String role,
          int limit = 10}) =>
      "$baseUrl/groups/$groupId/invite/suggestions?q=${Uri.encodeQueryComponent(q)}&role=$role&limit=$limit";
  static String invitesNotifcations({required int? page, int? limit = 10}) =>
      "$baseUrl/groups/members/invitations?page=$page&limit=$limit";
  static String poetsRequests({required int? page, int? limit = 10}) =>
      "$baseUrl/groups/poets/requested?page=$page&limit=$limit";
  static const String acceptOrRejectInviteRequest =
      "$baseUrl/groups/respond/member";

  //Socket (Node REST)
  static String duelState(int groupId) => "$socketUrl/api/groups/$groupId/state";
  static String duelAudioUpload(int groupId) =>
      "$socketUrl/api/groups/$groupId/audio";
  static String groupComments(
          {required int? page, int? limit = 10, int? groupId}) =>
      "$socketUrl/api/comments/$groupId?page=$page&limit=$limit";
  static const String postComment = "$socketUrl/api/comments";

  // Chat (Node REST)
  static String fetchChatsList({required int? page, int limit = 20}) =>
      "$socketUrl/api/chats?page=$page&limit=$limit";

  static String fetchMessages(
      {required String chatId, String? after, String? before, int limit = 50}) {
    final cursor = after != null
        ? '&after=$after'
        : before != null
            ? '&before=$before'
            : '';
    return "$socketUrl/api/chats/$chatId/messages?limit=$limit$cursor";
  }

  static const String chatsUnreadCount = "$socketUrl/api/chats/unread-count";

  // Matchmaking pool (Node REST)
  static const String poolStatus = "$socketUrl/api/pool/status";
}
