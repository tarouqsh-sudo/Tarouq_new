import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/models/group_status.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/main.dart';

import '../../home/view/tabs/all_groups_tab/model/group_list_model.dart';

class GroupModel {
  final int id;
  final int userId;
  final String type;

  /// The duel's name and picture change live (`group:info-updated`, 39a).
  String name;
  final String? description;
  String? image;
  final String poetCount;
  final int themeId;
  final DateTime createdAt;
  final DateTime updatedAt;
  ThemeDetail? theme;
  bool isFavorite;
  bool isJoined;
  bool isRequested;
  int membersCount;
  List<GroupMember>? groupPoets;
  List<GroupMember>? databaseGroupPoets;
  List<GroupMember>? groupManagers;
  double? applauseSpeed;
  double? audienceSpeed;

  final List<Background>? backgrounds;
  final UserModel? user;
  GroupStatus status;

  /// Live duel fields, filled from the socket (`group:state` and friends),
  /// never from REST.
  ///
  /// The owner's user id; null until a poet or manager has subscribed once.
  String? ownerId;

  /// A duel made by the matchmaking pool: nobody can be removed or delete
  /// it. From Laravel's `is_pool`, or set when we come from `pool:started`.
  bool isPool = false;

  /// The pool duel's one host (40a): the first poet of the duel order, from
  /// `pool:started` and `group:state`. Null for an ordinary duel, whose host
  /// is the owner. It never changes during the duel.
  String? hostId;

  /// When a pool duel ended (Laravel's `finished_at`). A finished pool duel
  /// is final: nobody can start, stop or reset it again.
  DateTime? finishedAt;

  /// A pool duel that has ended: from Laravel's `finished_at`, Node's
  /// `group:state` / `receive:finished`.
  bool get isFinishedPool =>
      isPool && (finishedAt != null || status == GroupStatus.finished);

  /// Live room state from REST (contract C8), read by the list cards.
  /// `true` only while the duel runs (`live_status = started`); stopped is
  /// not live.
  bool isLive;

  /// Poets in the live room.
  int activePoetsCount;

  /// Audience in the live room (not [membersCount], which counts joined
  /// members).
  int audienceCount;

  /// The caller's role in this group from Laravel (25b): `owner`,
  /// `manager`, `poet` (accepted and a poet account now) or `user`
  /// (pending, guests, someone who switched away from poet). Null from
  /// payloads that don't carry it.
  String? myRole;

  /// The owner holds a poet seat.
  bool ownerPerforms;

  /// Poets a start needs: 2 for a `two` group, 4 for a `four` group.
  int get requiredPoets => poetCount == 'four' ? 4 : 2;

  GroupModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.name,
    this.description,
    this.image,
    required this.poetCount,
    required this.themeId,
    required this.createdAt,
    required this.updatedAt,
    this.theme,
    required this.membersCount,
    this.isFavorite = false,
    this.isJoined = false,
    this.isRequested = false,
    this.user,
    this.groupPoets,
    this.databaseGroupPoets,
    this.groupManagers,
    this.backgrounds,
    this.status = GroupStatus.not_started,
    this.applauseSpeed,
    this.audienceSpeed,
    this.isPool = false,
    this.finishedAt,
    this.isLive = false,
    this.activePoetsCount = 0,
    this.audienceCount = 0,
    this.myRole,
    this.ownerPerforms = false,
  });

  factory GroupModel.fromJson(Map<String, dynamic> json) => GroupModel(
        id: json["id"],
        userId: json["user_id"],
        type: json["type"],
        name: json["name"],
        description: json["description"],
        image: json["image"],
        poetCount: json["poet_count"],
        themeId: json["theme_id"],
        createdAt: DateTime.parse(json["created_at"]),
        updatedAt: DateTime.parse(json["updated_at"]),
        membersCount: json["members_count"],
        theme:
            json["theme"] != null ? ThemeDetail.fromJson(json["theme"]) : null,
        user: json["user"] == null ? null : UserModel.fromJson(json["user"]),
        isFavorite: json["is_favorite"],
        isJoined: json["is_joined"],
        isRequested: json["is_requested"],
        databaseGroupPoets: json["group_poets"] == null
            ? []
            : List<GroupMember>.from(
                json["group_poets"]!.map((x) => GroupMember.fromJson(x))),
        groupPoets: json["group_poets"] == null
            ? []
            : List<GroupMember>.from(
                json["group_poets"]!.map((x) => GroupMember.fromJson(x))),
        groupManagers: json["group_managers"] == null
            ? []
            : List<GroupMember>.from(
                json["group_managers"]!.map((x) => GroupMember.fromJson(x))),
        backgrounds: json["backgrounds"] == null
            ? []
            : List<Background>.from(
                json["backgrounds"]!.map((x) => Background.fromJson(x))),
        applauseSpeed: json["applause_speed"] != null
            ? double.tryParse(json["applause_speed"].toString())
            : null,
        audienceSpeed: json["audience_speed"] != null
            ? double.tryParse(json["audience_speed"].toString())
            : null,
        isPool: json["is_pool"] == true || json["is_pool"] == 1,
        finishedAt: DateTime.tryParse(json["finished_at"]?.toString() ?? ''),
        // A pool duel with `finished_at` is finished; otherwise Laravel's
        // `live_status` (from Node) until `group:state` corrects it.
        status: json["status"] != null
            ? GroupStatus.fromString(json["status"].toString())
            : (json["is_pool"] == true || json["is_pool"] == 1) &&
                    json["finished_at"] != null
                ? GroupStatus.finished
                : json["live_status"] != null
                    ? GroupStatus.fromString(json["live_status"].toString())
                    : GroupStatus.not_started,
        isLive: json["is_live"] == true || json["is_live"] == 1,
        activePoetsCount:
            int.tryParse(json["active_poets_count"]?.toString() ?? '') ?? 0,
        audienceCount:
            int.tryParse(json["audience_count"]?.toString() ?? '') ?? 0,
        myRole: json["my_role"]?.toString(),
        ownerPerforms:
            json["owner_performs"] == true || json["owner_performs"] == 1,
      );
  UserModel? get currentUser => MyApp.navigatorKey.currentState?.context
      .read<ProfileCubit>()
      .getCachedUser();

  bool get canStartGroup {
    if (groupPoets == null) return false;

    // Check if type is "2" or "4" and match it with poets count
    final requiredPoets = type == 'two' ? 2 : 4;
    return groupPoets!.length == requiredPoets;
  }

  /// From [myRole] when the server sent it, instead of guessing from ids
  /// and lists. In a pool duel the owner is the hidden system account, so
  /// nobody is the creator or a manager there.
  bool get isCreator =>
      myRole != null ? myRole == 'owner' : currentUser?.id == userId;

  bool get isManager => myRole != null
      ? myRole == 'manager'
      : groupManagers?.any((manager) => manager.id == currentUser?.id) ??
          false;

  bool get hasPrivileges => isCreator || isManager;

  /// In the poets list, unless the server says we aren't a poet here (a
  /// pending poet, or an account that switched to user keeps its row).
  bool get isGroupPoet =>
      (myRole == null || myRole == 'poet' || myRole == 'owner') &&
      (groupPoets?.any((poet) => poet.id == currentUser?.id) ?? false);

  /// A poet seat kept while the account is a user (18b): the server still
  /// lists us among the group's poets, but counts us as neither a poet here
  /// (`my_role: user`) nor a member (`is_joined: false`), and refuses a join
  /// ("أنت بالفعل عضو في المجموعة"). We watch as audience and get the seat
  /// back by switching to poet. Never POST /groups/leave for it: that gives
  /// the seat up. Read from the server's list ([databaseGroupPoets]): the
  /// live roster in [groupPoets] only has poets in the room.
  bool get hasKeptPoetSeat {
    final me = currentUser;
    if (me == null || isPool) return false;
    final userNow =
        myRole != null ? myRole == 'user' : me.accountRole == 'user';
    return userNow &&
        (databaseGroupPoets ?? const <GroupMember>[])
            .any((poet) => poet.id == me.id);
  }
}

class GroupMember extends Equatable {
  final int? id;
  final int? groupId;
  final String? userName;
  final String? userImage;
  final String? role;

  /// @handle; null for accounts the server hasn't given one yet.
  final String? username;

  /// Duel presence: `online`, or `away` during the grace period after a
  /// disconnect (the member keeps their place for 75 s).
  final String presence;

  /// The group's owner (keeps every host control, can't be removed).
  final bool isOwner;

  /// Index in the turn order (`group:state` only).
  final int? order;

  const GroupMember({
    this.id,
    this.groupId,
    this.userName,
    this.userImage,
    this.role,
    this.username,
    this.presence = 'online',
    this.isOwner = false,
    this.order,
  });

  bool get isAway => presence == 'away';

  /// Reads both shapes: Laravel's `{ id, groupId, name, image, username,
  /// role }` and the realtime roster `{ user: { id, name, username, image,
  /// … }, presence, isOwner, order? }` where `user` is the server's user
  /// block. Laravel said `userName` / `userImage` before 39a, and some old
  /// socket roster items still do.
  factory GroupMember.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    if (user is Map) {
      return GroupMember(
        id: int.tryParse(user['id'].toString()),
        groupId: int.tryParse(json['groupId']?.toString() ?? ''),
        userName: user['name']?.toString(),
        userImage: user['image']?.toString(),
        username: user['username']?.toString(),
        role: json['role']?.toString(),
        presence: json['presence']?.toString() ?? 'online',
        isOwner: json['isOwner'] == true,
        order: int.tryParse(json['order']?.toString() ?? ''),
      );
    }
    return GroupMember(
      id: int.tryParse(json["id"].toString()),
      groupId: int.tryParse(json["groupId"]?.toString() ?? ''),
      userName: (json["name"] ?? json["userName"])?.toString(),
      userImage: (json["image"] ?? json["userImage"])?.toString(),
      // Laravel's group_poets / group_managers items carry it too (17).
      username: (json["username"]?.toString().isNotEmpty ?? false)
          ? json["username"].toString()
          : null,
      role: json["role"],
    );
  }
  Map<String, dynamic> toJson() => {
        "id": id,
        "groupId": groupId,
        "name": userName,
        "image": userImage,
        "role": role
      };

  GroupMember copyWith({String? presence}) => GroupMember(
        id: id,
        groupId: groupId,
        userName: userName,
        userImage: userImage,
        role: role,
        username: username,
        presence: presence ?? this.presence,
        isOwner: isOwner,
        order: order,
      );

  /// The same member with the name, @username and picture from a
  /// `user:updated` (39a). A null [image] means "no picture".
  GroupMember withProfile(
          {required String? name, String? username, String? image}) =>
      GroupMember(
        id: id,
        groupId: groupId,
        userName: name ?? userName,
        userImage: image,
        role: role,
        username: username,
        presence: presence,
        isOwner: isOwner,
        order: order,
      );

  @override
  List<Object?> get props =>
      [id, groupId, userName, userImage, role, presence, isOwner, order];
}
