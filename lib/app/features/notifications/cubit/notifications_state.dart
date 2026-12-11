part of 'notifications_cubit.dart';

class NotificationsState extends PaginatedState<AppNotification> {
  final UnreadCounts unread;

  const NotificationsState({
    super.status,
    super.error,
    super.items,
    super.hasReachedMax,
    this.unread = const UnreadCounts(),
  });

  @override
  NotificationsState copyWith({
    Status? status,
    CustomDioException? error,
    List<AppNotification>? items,
    bool? hasReachedMax,
    UnreadCounts? unread,
  }) =>
      NotificationsState(
        status: status ?? this.status,
        error: error ?? this.error,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
        unread: unread ?? this.unread,
      );

  @override
  List<Object?> get props => [
        ...super.props,
        unread.notifications,
        unread.system,
        unread.chats,
        unread.total,
      ];
}
