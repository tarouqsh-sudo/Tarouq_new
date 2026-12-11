part of 'group_cubit.dart';

class GroupState extends PaginatedState<Comment> {
  final Status saveGroupStatus;
  final Status inviteStatus;
  final Status groupDetailStatus;
  final Status joinGroupStatus;
  final Status leaveGroupStatus;
  final Status sendFlashStatus;
  final Status socketUpdateStatus;
  final Status addCommentStatus;
  final Status countedCommentsStatus; // Add this line
  String? destinationScreen;
  dynamic destinationArguments;
  final Status? groupDeleteStatus; // Add this

  final List<Comment>? countedComments; // Add this line
  final GroupModel? group;
  final CustomDioException? e;
  final int? joiningGroupId;
  final int? leavingGroupId;
  final List<Flash> activeFlashes;
  final int? activePoetId;
  final bool wasRemovedFromGroup;

  /// The server refused our `group:subscribe` (34a): a private duel we
  /// aren't a member of, or a duel that's gone. We're not in its room.
  final bool duelUnavailable;

  /// A host blocked us from this duel (41a): the screen says so and leaves,
  /// and the duel is hidden from our lists.
  final bool blockedFromGroup;

  /// Bumped whenever the (mutable) group changes in place, so a state with
  /// the same group object still counts as a new state and rebuilds.
  final int revision;

  GroupState({
    this.group,
    this.saveGroupStatus = Status.initial,
    this.inviteStatus = Status.initial,
    this.groupDetailStatus = Status.initial,
    this.joinGroupStatus = Status.initial,
    this.leaveGroupStatus = Status.initial,
    this.sendFlashStatus = Status.initial,
    this.socketUpdateStatus = Status.initial,
    this.addCommentStatus = Status.initial,
    this.countedCommentsStatus = Status.initial, // Add this line
    this.countedComments, // Add this line
    this.e,
    this.joiningGroupId,
    this.leavingGroupId,
    this.activeFlashes = const [],
    this.activePoetId,
    this.wasRemovedFromGroup = false,
    this.duelUnavailable = false,
    this.blockedFromGroup = false,
    this.revision = 0,
    super.status,
    super.error,
    super.items,
    super.hasReachedMax,
    this.destinationScreen,
    this.destinationArguments,
    this.groupDeleteStatus, // Add this
  });

  @override
  GroupState copyWith({
    // Status? status,
    Status? commentsStatus,
    GroupModel? group,
    List<Comment>? comments,
    // CustomDioException? error,
    int? activePoetId,
    // copyWith(activePoetId: null) keeps the old id; this clears it (no turn
    // while the duel isn't running, or after a stop).
    bool clearActivePoetId = false,
    Status? saveGroupStatus,
    Status? inviteStatus,
    Status? groupDetailStatus,
    Status? joinGroupStatus,
    Status? leaveGroupStatus,
    Status? sendFlashStatus,
    Status? socketUpdateStatus,
    Status? addCommentStatus,
    Status? countedCommentsStatus, // Add this line
    List<Comment>? countedComments, // Add this line
    CustomDioException? e,
    int? joiningGroupId,
    int? leavingGroupId,
    List<Flash>? activeFlashes,
    Status? status,
    CustomDioException? error,
    List<Comment>? items,
    bool? hasReachedMax,
    bool? wasRemovedFromGroup,
    bool? duelUnavailable,
    bool? blockedFromGroup,
    String? destinationScreen,
    dynamic destinationArguments,
    Status? groupDeleteStatus,
    int? revision,
  }) {
    return GroupState(
      revision: revision ?? this.revision,
      group: group ?? this.group,
      activePoetId:
          clearActivePoetId ? null : activePoetId ?? this.activePoetId,
      saveGroupStatus: saveGroupStatus ?? this.saveGroupStatus,
      inviteStatus: inviteStatus ?? this.inviteStatus,
      groupDetailStatus: groupDetailStatus ?? this.groupDetailStatus,
      joinGroupStatus: joinGroupStatus ?? this.joinGroupStatus,
      leaveGroupStatus: leaveGroupStatus ?? this.leaveGroupStatus,
      sendFlashStatus: sendFlashStatus ?? this.sendFlashStatus,
      socketUpdateStatus: socketUpdateStatus ?? this.socketUpdateStatus,
      e: e,
      joiningGroupId: joiningGroupId ?? this.joiningGroupId,
      leavingGroupId: leavingGroupId ?? this.leavingGroupId,
      addCommentStatus: addCommentStatus ?? this.addCommentStatus,
      activeFlashes: activeFlashes ?? this.activeFlashes,
      status: status ?? this.status,
      error: error ?? this.error,
      items: items ?? this.items,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      wasRemovedFromGroup: wasRemovedFromGroup ?? this.wasRemovedFromGroup,
      duelUnavailable: duelUnavailable ?? this.duelUnavailable,
      blockedFromGroup: blockedFromGroup ?? this.blockedFromGroup,
      countedComments: countedComments ?? this.countedComments,
      countedCommentsStatus:
          countedCommentsStatus ?? this.countedCommentsStatus,
      destinationScreen: destinationScreen ?? this.destinationScreen,
      destinationArguments: destinationArguments ?? this.destinationArguments,
      groupDeleteStatus: groupDeleteStatus ?? this.groupDeleteStatus,
    );
  }

  @override
  List<Object?> get props => [
        ...super.props,
        group,
        saveGroupStatus,
        inviteStatus,
        groupDetailStatus,
        joinGroupStatus,
        leaveGroupStatus,
        sendFlashStatus,
        socketUpdateStatus,
        group,
        e,
        joiningGroupId,
        leavingGroupId,
        activeFlashes,
        activePoetId,
        wasRemovedFromGroup,
        duelUnavailable,
        blockedFromGroup,
        countedCommentsStatus,
        destinationArguments,
        destinationScreen,
        groupDeleteStatus,
        revision,
      ];
  @override
  String toString() {
    return 'GroupState: { saveGroupStatus: $saveGroupStatus,inviteStatus: $inviteStatus ,groupDetailStatus: $groupDetailStatus ,joinGroupStatus: $joinGroupStatus, leaveGroupStatus: $leaveGroupStatus ,sendFlashStatus: $sendFlashStatus,activeFlashes:$activeFlashes ,activePoetId: $activePoetId,wasRemovedFromGroup: $wasRemovedFromGroup ,  group: ${group?.toString() ?? 'None'}, error: ${e?.message ?? 'None'} }';
  }
}
