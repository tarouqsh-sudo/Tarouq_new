part of 'invite_notification_cubit.dart';

class InviteNotificationState extends PaginatedState<InviteModel> {
  final Status inviteRespondStatus;

  const InviteNotificationState(
      {super.status,
      super.error,
      super.items,
      super.hasReachedMax,
      this.inviteRespondStatus = Status.initial});
  @override
  InviteNotificationState copyWith(
      {Status? status,
      dynamic error,
      List<InviteModel>? items,
      bool? hasReachedMax,
      Status? inviteRespondStatus}) {
    return InviteNotificationState(
        status: status ?? this.status,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
        error: error ?? this.error,
        inviteRespondStatus: inviteRespondStatus ?? this.inviteRespondStatus);
  }

  @override
  List<Object?> get props => [...super.props, inviteRespondStatus];

  @override
  String toString() {
    return 'InviteNotificationsState: {inviteRespondStatus: $inviteRespondStatus, ${super.toString()} }';
  }
}
