part of 'auth_cubit.dart';

class AuthState extends Equatable {
  const AuthState(
      {this.registerStatus = Status.initial,
      this.loginStatus = Status.initial,
      this.logoutStatus = Status.initial,
      this.sendCodeStatus = Status.initial,
      this.checkCodeStatus = Status.initial,
      this.changePassword = Status.initial,
      this.authenticationData,
      this.e});

  final Status registerStatus;
  final AuthenticationModelData? authenticationData;
  final Status loginStatus;
  final Status logoutStatus;
  final Status sendCodeStatus;
  final Status checkCodeStatus;
  final Status changePassword;
  final CustomDioException? e;

  @override
  List<Object?> get props => [
        registerStatus,
        authenticationData,
        loginStatus,
        logoutStatus,
        sendCodeStatus,
        changePassword,
        checkCodeStatus,
        e
      ];

  AuthState copyWith(
      {Status? registerStatus,
      AuthenticationModelData? authenticationData,
      Status? loginStatus,
      Status? logoutStatus,
      Status? sendCodeStatus,
      Status? checkCodeStatus,
      Status? changePassword,
      CustomDioException? e}) {
    return AuthState(
        registerStatus: registerStatus ?? this.registerStatus,
        authenticationData: authenticationData ?? this.authenticationData,
        loginStatus: loginStatus ?? this.loginStatus,
        logoutStatus: logoutStatus ?? this.logoutStatus,
        sendCodeStatus: sendCodeStatus ?? this.sendCodeStatus,
        checkCodeStatus: checkCodeStatus ?? this.checkCodeStatus,
        changePassword: changePassword ?? this.changePassword,
        e: e ?? this.e);
  }

  @override
  String toString() {
    return 'AuthState: { registerStatus: $registerStatus, loginStatus: $loginStatus, logoutStatus: $logoutStatus, sendCodeStatus: $sendCodeStatus, checkCodeStatus: $checkCodeStatus, changePassword: $changePassword, authenticationData: ${authenticationData?.toString() ?? 'None'}, error: ${e?.message ?? 'None'} }';
  }
}
