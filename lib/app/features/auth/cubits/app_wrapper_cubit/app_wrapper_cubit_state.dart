part of 'app_wrapper_cubit.dart';

enum UserState {
  initial,
  userAuthLoading,
  userUnauthenticated,
  userAuthenticated,
  userLoggingOutLoading,
  userLoggingOutFailed,
  userLoggingOutSuccess,
  userForceUpdate,

  /// 41a: an admin blocked the account. The session is cleared and the app
  /// says why ([AppWrapperCubitState.blockReason]).
  userAccountBlocked,
}

class AppWrapperCubitState extends Equatable {
  const AppWrapperCubitState(
      {this.userState = UserState.initial, this.error, this.blockReason});
  final CustomDioException? error;
  final UserState userState;

  /// Why the account was blocked (41a), when the admin gave a reason.
  final String? blockReason;

  @override
  List<Object?> get props => [userState, error, blockReason];

  AppWrapperCubitState copyWith({
    UserState? userState,
    CustomDioException? error,
    String? blockReason,
  }) {
    return AppWrapperCubitState(
      userState: userState ?? this.userState,
      error: error ?? this.error,
      blockReason: blockReason ?? this.blockReason,
    );
  }
}
