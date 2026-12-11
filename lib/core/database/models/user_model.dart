import 'package:hive/hive.dart';
part 'user_model.g.dart';

//TODO: run this command to generate the file whenever you change the model: flutter pub run build_runner build
@HiveType(typeId: 0)
class UserModel extends HiveObject {
  @HiveField(0)
  final int id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String? phoneCode;

  @HiveField(3)
  final String? phone;

  @HiveField(4)
  final String language;

  @HiveField(5)
  final String? image;

  @HiveField(6)
  final String accountRole;

  @HiveField(7)
  final String accountStatus;

  @HiveField(8)
  final dynamic verifiedAt;

  @HiveField(9)
  final String loginProvider;

  @HiveField(10)
  final PoetModel? poet;

  @HiveField(11)
  final int diamonds;
  @HiveField(12)
  final int? postsLikeCount;
  @HiveField(13)
  final int? followersCount;
  @HiveField(14)
  final int? followingCount;
  @HiveField(15)
  FollowStatus? status;
  @HiveField(16)
  List<ThemeDetail>? userThemes;
  @HiveField(17)
  final List<UserSubscription>? subscriptions;

  /// Unique @handle, always lowercase. Null until the server has given
  /// this user one.
  @HiveField(18)
  final String? username;

  /// Online now (REST, contract C8). Not persisted: the first paint of the
  /// green dot, which the presence socket then keeps up to date.
  bool? isOnline;

  /// Whether this user follows the current (logged in) user.
  /// Not persisted in hive, it only makes sense for a freshly fetched remote profile.
  FollowStatus? followerStatus;

  UserModel({
    required this.id,
    required this.name,
    required this.phoneCode,
    required this.phone,
    required this.language,
    this.image,
    required this.accountRole,
    required this.accountStatus,
    this.verifiedAt,
    required this.loginProvider,
    this.poet,
    required this.diamonds,
    required this.postsLikeCount,
    required this.followersCount,
    required this.followingCount,
    this.status,
    required this.userThemes,
    this.subscriptions,
    this.username,
    this.isOnline,
    this.followerStatus,
  });

  /// The same user with another [poet] profile.
  UserModel withPoet(PoetModel? poet) => UserModel(
        id: id,
        name: name,
        phoneCode: phoneCode,
        phone: phone,
        language: language,
        image: image,
        accountRole: accountRole,
        accountStatus: accountStatus,
        verifiedAt: verifiedAt,
        loginProvider: loginProvider,
        poet: poet,
        diamonds: diamonds,
        postsLikeCount: postsLikeCount,
        followersCount: followersCount,
        followingCount: followingCount,
        status: status,
        userThemes: userThemes,
        subscriptions: subscriptions,
        username: username,
        isOnline: isOnline,
        followerStatus: followerStatus,
      );

  /// This user after a `user:updated { id, name, username, image }` (39a):
  /// a null [image] means "no picture".
  UserModel withProfile(
          {required String name, String? username, String? image}) =>
      UserModel(
        id: id,
        name: name,
        phoneCode: phoneCode,
        phone: phone,
        language: language,
        image: image,
        accountRole: accountRole,
        accountStatus: accountStatus,
        verifiedAt: verifiedAt,
        loginProvider: loginProvider,
        poet: poet,
        diamonds: diamonds,
        postsLikeCount: postsLikeCount,
        followersCount: followersCount,
        followingCount: followingCount,
        status: status,
        userThemes: userThemes,
        subscriptions: subscriptions,
        username: username,
        isOnline: isOnline,
        followerStatus: followerStatus,
      );

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json["id"],
        name: json["name"],
        phoneCode: json["phone_code"],
        phone: json["phone"],
        language: json["language"],
        image: json["image"],
        accountRole: json["account_role"],
        accountStatus: json["account_status"],
        verifiedAt: json["verified_at"],
        loginProvider: json["login_provider"],
        poet: json["poet"] != null ? PoetModel.fromJson(json["poet"]) : null,
        diamonds: json["diamonds"],
        postsLikeCount: json["posts_like_count"] ??= 0,
        followersCount: json["followers_count"] ??= 0,
        followingCount: json["following_count"] ??= 0,
        status: json["following_status"] != null
            ? FollowStatus.values.byName(json["following_status"])
            : FollowStatus.rejected,
        userThemes: json["user_themes"] == null
            ? []
            : List<ThemeDetail>.from(
                json["user_themes"].map((x) => ThemeDetail.fromJson(x))),
        subscriptions: json["subscriptions"] == null
            ? []
            : List<UserSubscription>.from(json["subscriptions"]!
                .map((x) => UserSubscription.fromJson(x))),
        username: (json["username"]?.toString().isNotEmpty ?? false)
            ? json["username"].toString()
            : null,
        isOnline: json["is_online"] is bool ? json["is_online"] : null,
        followerStatus: _parseFollowerStatus(json),
      );

  /// The backend may expose "does this user follow me" under different keys
  /// (and either as a status string or as a boolean), so we accept them all.
  static FollowStatus? _parseFollowerStatus(Map<String, dynamic> json) {
    final raw = json["follower_status"] ??
        json["followed_status"] ??
        json["is_follower"] ??
        json["is_following_me"] ??
        json["follows_me"];
    if (raw == null) return null;
    if (raw is bool) return raw ? FollowStatus.accepted : FollowStatus.rejected;
    if (raw is num) return raw != 0 ? FollowStatus.accepted : FollowStatus.rejected;
    try {
      return FollowStatus.values.byName(raw.toString());
    } catch (_) {
      return null;
    }
  }
}

@HiveType(typeId: 1)
class PoetModel extends HiveObject {
  @HiveField(0)
  final int id;

  @HiveField(1)
  final List<Specialization> specializations;

  @HiveField(2)
  final String? literaryTitle;

  @HiveField(3)
  final String? biography;

  @HiveField(4)
  final String? address;

  @HiveField(5)
  final DateTime? birthDate;

  PoetModel({
    required this.id,
    required this.specializations,
    this.literaryTitle,
    this.biography,
    this.address,
    this.birthDate,
  });

  factory PoetModel.fromJson(Map<String, dynamic> json) => PoetModel(
        id: json["id"],
        specializations: List<Specialization>.from(
            (json["specializations"] ?? []).map((x) => Specialization.fromJson(x))),
        literaryTitle: json["literary_title"],
        biography: json["biography"],
        address: json["address"],
        birthDate: DateTime.tryParse(json["birth_date"]?.toString() ?? ''),
      );
}

@HiveType(typeId: 2)
class Specialization extends HiveObject {
  @HiveField(0)
  final int id;

  @HiveField(1)
  final String name;

  Specialization({
    required this.id,
    required this.name,
  });

  factory Specialization.fromJson(Map<String, dynamic> json) => Specialization(
        id: json["id"],
        name: json["name"],
      );
}

@HiveType(typeId: 3)
enum FollowStatus {
  @HiveField(0)
  pending,
  @HiveField(1)
  accepted,
  @HiveField(2)
  rejected,
  @HiveField(3)
  requested
}

@HiveType(typeId: 4)
class ThemeDetail {
  @HiveField(1)
  final int id;
  @HiveField(2)
  final String name;
  @HiveField(3)
  final String image;
  @HiveField(4)
  final double cost;
  @HiveField(5)
  final int refereersCount;
  @HiveField(6)
  final List<Gift> gifts;
  @HiveField(7)
  final List<Flash> flashs;
  @HiveField(8)
  final List<Background>? backgrounds;
  @HiveField(9)
  final bool isPaid;
  @HiveField(10)
  final Background? activeBackground;

  ThemeDetail(
      {required this.id,
      required this.name,
      required this.image,
      required this.cost,
      required this.refereersCount,
      required this.gifts,
      required this.flashs,
      required this.backgrounds,
      required this.isPaid,
      this.activeBackground});

  factory ThemeDetail.fromJson(Map<String, dynamic> json) => ThemeDetail(
        id: json["id"],
        name: json["name"],
        image: json["image"],
        cost: double.parse(json["cost"].toString()),
        refereersCount: json["refereers_count"],
        gifts: List<Gift>.from(json["gifts"].map((x) => Gift.fromJson(x))),
        flashs: List<Flash>.from(json["flashs"].map((x) => Flash.fromJson(x))),
        backgrounds: json["backgrounds"] == null
            ? []
            : List<Background>.from(
                json["backgrounds"].map((x) => Background.fromJson(x))),
        isPaid: json['is_paid'],
        activeBackground: json['active_background'] != null
            ? Background.fromJson(json['active_background'])
            : null,
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "image": image,
        "cost": cost,
        "refereers_count": refereersCount,
        "gifts": List<dynamic>.from(gifts.map((x) => x.toJson())),
        "flashs": List<dynamic>.from(flashs.map((x) => x.toJson())),
        "backgrounds": backgrounds == null
            ? []
            : List<dynamic>.from(backgrounds!.map((x) => x.toJson())),
        "is_paid": isPaid,
        "active_background": activeBackground?.toJson(),
      };
}

@HiveType(typeId: 5)
class Background {
  @HiveField(1)
  final int id;
  @HiveField(2)
  final String background;

  Background({
    required this.id,
    required this.background,
  });

  factory Background.fromJson(Map<String, dynamic> json) => Background(
        id: json["id"],
        background: json["background"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "background": background,
      };
}

@HiveType(typeId: 6)
class Flash {
  @HiveField(1)
  final int id;
  @HiveField(2)
  final String name;
  @HiveField(3)
  final String filePath;

  Flash({required this.id, required this.name, required this.filePath});

  factory Flash.fromJson(Map<String, dynamic> json) =>
      Flash(id: json["id"], name: json["name"], filePath: json["file_path"]);

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "file_path": filePath,
      };
}

@HiveType(typeId: 7)
class Gift {
  @HiveField(1)
  final int id;
  @HiveField(2)
  final String name;
  @HiveField(3)
  final int diamond;
  @HiveField(4)
  final String icon;
  Gift(
      {required this.id,
      required this.name,
      required this.diamond,
      required this.icon});

  factory Gift.fromJson(Map<String, dynamic> json) => Gift(
      id: json["id"],
      name: json["name"],
      diamond: json["diamond"],
      icon: json["icon"]);

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "diamond": diamond,
        "icon": icon,
      };
}

@HiveType(typeId: 8)
class UserSubscription {
  @HiveField(1)
  final int? id;
  @HiveField(2)
  final String? name;
  @HiveField(3)
  final int? isPaid;
  @HiveField(4)
  final double? cost;
  @HiveField(5)
  final String? durationType;
  @HiveField(6)
  final int? billingCycleDays;
  @HiveField(7)
  final int? available;
  @HiveField(8)
  final DateTime? startDate;
  @HiveField(9)
  final DateTime? endDate;

  UserSubscription({
    this.id,
    this.name,
    this.isPaid,
    this.cost,
    this.durationType,
    this.billingCycleDays,
    this.available,
    this.startDate,
    this.endDate,
  });

  factory UserSubscription.fromJson(Map<String, dynamic> json) =>
      UserSubscription(
        id: json["id"],
        name: json["name"],
        isPaid: json["is_paid"],
        cost: double.parse(json["cost"].toString()),
        durationType: json["duration_type"],
        billingCycleDays: json["billing_cycle_days"],
        available: json["available"],
        startDate: json["start_date"] == null
            ? null
            : DateTime.parse(json["start_date"]),
        endDate:
            json["end_date"] == null ? null : DateTime.parse(json["end_date"]),
      );

  bool get isExpired => endDate != null && DateTime.now().isAfter(endDate!);

  /// Whether this one runs later than [other]: the later end (no end is
  /// latest), then the later start.
  bool endsAfter(UserSubscription other) {
    if (endDate != other.endDate) {
      if (endDate == null) return true;
      if (other.endDate == null) return false;
      return endDate!.isAfter(other.endDate!);
    }
    final start = startDate, otherStart = other.startDate;
    if (start == null || otherStart == null) {
      return otherStart == null && start != null;
    }
    return start.isAfter(otherStart);
  }
}

extension UserSubscriptionCheck on UserModel {
  //TODO: check if the backend make it based on number not status
  bool get isAppleReviewAccount {
    if(id == 3) return true;
    if (accountRole != 'poet') return false;
    final status = accountStatus.toLowerCase();
    final provider = loginProvider.toLowerCase();
    return status == 'review' ||
        status == 'apple_review' ||
        status == 'app_review' ||
        provider == 'apple_review';
  }

  bool get needsSubscription {
    if (isAppleReviewAccount) return false;
    if (accountRole != 'poet') return false;
    return currentSubscription?.isExpired ?? true;
  }

  /// The subscription that counts now: the active one that runs longest,
  /// else the one that ended last. The server lists them oldest first, so
  /// the first one can have expired while a later one is still running.
  UserSubscription? get currentSubscription {
    final subs = subscriptions;
    if (subs == null || subs.isEmpty) return null;
    final active = subs.where((s) => !s.isExpired).toList();
    return (active.isNotEmpty ? active : subs)
        .reduce((a, b) => b.endsAfter(a) ? b : a);
  }
}
