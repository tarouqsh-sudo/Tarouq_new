import 'package:equatable/equatable.dart';

import '../api/errors/custom_errors.dart';

enum Status { initial, loading, loaded, failed }

abstract class FeatureState extends Equatable {
  final Status status;
  final CustomDioException? error;

  const FeatureState({this.status = Status.initial, this.error});

  @override
  List<Object?> get props => [status, error];
}

// State for paginated features
class PaginatedState<T> extends FeatureState {
  final List<T> items;
  final bool hasReachedMax;

  const PaginatedState({
    super.status,
    super.error,
    this.items = const [],
    this.hasReachedMax = true,
  });

  @override
  List<Object?> get props => [...super.props, items, hasReachedMax];

  @override
  String toString() {
    return 'PaginatedState: { status: $status, error: ${error?.message ?? 'None'}, items: ${items.length}, hasReachedMax: $hasReachedMax }';
  }

  PaginatedState<T> copyWith({
    Status? status,
    CustomDioException? error,
    List<T>? items,
    bool? hasReachedMax,
  }) =>
      PaginatedState<T>(
        status: status ?? this.status,
        error: error ?? this.error,
        items: items ?? this.items,
        hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      );
}
