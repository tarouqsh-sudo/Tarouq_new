part of 'followers_and_following_cubit.dart';

class FollowersAndFollowingState extends Equatable {
  final PaginatedState<FollowingDetail> followersState;
  final PaginatedState<FollowingDetail> followingState;
  final Status toggleFollowStatus;

  const FollowersAndFollowingState(
      {this.followersState = const PaginatedState(),
      this.followingState = const PaginatedState(),
      this.toggleFollowStatus = Status.initial});

  @override
  List<Object?> get props =>
      [followersState, followingState, toggleFollowStatus];

  FollowersAndFollowingState copyWith(
          {PaginatedState<FollowingDetail>? followersState,
          PaginatedState<FollowingDetail>? followingState,
          Status? toggleFollowStatus}) =>
      FollowersAndFollowingState(
          followersState: followersState ?? this.followersState,
          followingState: followingState ?? this.followingState,
          toggleFollowStatus: toggleFollowStatus ?? this.toggleFollowStatus);
}
