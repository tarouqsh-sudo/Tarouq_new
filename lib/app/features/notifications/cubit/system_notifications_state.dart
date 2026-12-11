part of 'system_notifications_cubit.dart';

class SystemNotificationsState extends PaginatedState<AppNotification> {
  /// The system notification just opened from its push (or from الكل),
  /// shown highlighted for a few seconds (44a).
  final int? highlightId;

  const SystemNotificationsState({
    super.status,
    super.error,
    super.items,
    super.hasReachedMax,
    this.highlightId,
  });

  @override
  SystemNotificationsState copyWith({
    Status? status,
    CustomDioException? error,
    List<AppNotification>? items,
    bool? hasReachedMax,
    int? highlightId,
    bool clearHighlight = false,
  }) =>
      SystemNotificationsState(
        status: status ?? this.status,
        error: error ?? this.error,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
        highlightId: clearHighlight ? null : highlightId ?? this.highlightId,
      );

  @override
  List<Object?> get props => [...super.props, highlightId];
}
