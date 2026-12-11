part of 'theme_cubit.dart';

class ThemeState extends Equatable {
  final ThemeDetail? themeDetail;
  final Status status;
  final Status buyStatus;
  final UserModel? updatedUser;
  final CustomDioException? e;

  const ThemeState(
      {this.themeDetail,
      this.status = Status.initial,
      this.buyStatus = Status.initial,
      this.updatedUser,
      this.e});

  ThemeState copyWith({
    ThemeDetail? themeDetails,
    Status? buyStatus,
    CustomDioException? e,
    Status? status,
    UserModel? updatedUser,
  }) =>
      ThemeState(
          themeDetail: themeDetails ?? this.themeDetail,
          status: status ?? this.status,
          buyStatus: buyStatus ?? this.buyStatus,
          e: e ?? this.e,
          updatedUser: updatedUser ?? this.updatedUser);

  @override
  List<Object?> get props => [themeDetail, status, updatedUser, buyStatus, e];

  @override
  String toString() {
    return 'themeDetail: $themeDetail items, status: $status,buyStatus: $buyStatus, error: ${e?.message ?? 'None'}';
  }
}
