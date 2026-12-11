part of 'home_cubit.dart';

class HomeState extends Equatable {
  final List<BannerModelData> bannerList;
  final Status bannerStatus;
  final CustomDioException? e;
  HomeState(
      {this.bannerList = const [], this.bannerStatus = Status.initial, this.e});

  HomeState copyWith({
    List<BannerModelData>? bannerList,
    Status? bannerStatus,
    CustomDioException? e,
  }) =>
      HomeState(
        bannerList: bannerList ?? this.bannerList,
        bannerStatus: bannerStatus ?? this.bannerStatus,
        e: e ?? this.e,
      );

  @override
  List<Object?> get props => [bannerList, bannerStatus, e];

  @override
  String toString() {
    return 'bannerList: ${bannerList.length} items, bannerStatus: $bannerStatus, error: ${e?.message ?? 'None'}';
  }
}
