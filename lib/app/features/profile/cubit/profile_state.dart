part of 'profile_cubit.dart';

class ProfileState extends PaginatedState<PostModel> {
  final UserModel? profile;
  final UserModel? remoteUserProile;
  final Status profileStatus;
  final Status remoteUserStatus;
  final Status updatePasswordStatus;
  final Status updateProfileStatus;
  final Status toggleFollowStatus;
  final CustomDioException? profileError;

  const ProfileState({
    this.profile,
    this.remoteUserProile,
    this.profileStatus = Status.initial,
    this.remoteUserStatus = Status.initial,
    this.updatePasswordStatus = Status.initial,
    this.updateProfileStatus = Status.initial,
    this.toggleFollowStatus = Status.initial,
    this.profileError,
    super.status,
    super.error,
    super.items,
    super.hasReachedMax,
  });

  @override
  List<Object?> get props => [
        ...super.props,
        profile,
        profileStatus,
        updateProfileStatus,
        updatePasswordStatus,
        profileError,
        remoteUserProile,
        remoteUserStatus,
        toggleFollowStatus
      ];

  @override
  ProfileState copyWith({
    UserModel? profile,
    UserModel? remoteUserProile,
    Status? profileStatus,
    Status? remoteUserStatus,
    Status? updatePasswordStatus,
    Status? updateProfileStatus,
    Status? toggleFollowStatus,
    CustomDioException? profileError,
    Status? status,
    dynamic error,
    List<PostModel>? items,
    bool? hasReachedMax,
  }) =>
      ProfileState(
        profile: profile ?? this.profile,
        remoteUserProile: remoteUserProile ?? this.remoteUserProile,
        profileStatus: profileStatus ?? this.profileStatus,
        remoteUserStatus: remoteUserStatus ?? this.remoteUserStatus,
        updatePasswordStatus: updatePasswordStatus ?? this.updatePasswordStatus,
        updateProfileStatus: updateProfileStatus ?? this.updateProfileStatus,
        toggleFollowStatus: toggleFollowStatus ?? this.toggleFollowStatus,
        profileError: profileError ?? this.profileError,
        status: status ?? this.status,
        error: error ?? this.error,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      );

  @override
  String toString() {
    return 'ProfileState: { profile: $profile, profileStatus: $profileStatus, updateProfileStatus: $updateProfileStatus, updatePasswordStatus: $updatePasswordStatus, profileError: ${profileError?.message ?? 'None'}, remoteProfile: $remoteUserProile, remoteProfileStatus: $remoteUserStatus, toggleFollowStatus: $toggleFollowStatus ${super.toString()} }';
  }
}
