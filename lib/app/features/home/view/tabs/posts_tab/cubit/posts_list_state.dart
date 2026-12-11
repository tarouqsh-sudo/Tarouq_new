part of 'posts_list_cubit.dart';

class PostsListState extends PaginatedState<PostModel> {
  const PostsListState(
      {super.status, super.error, super.items, super.hasReachedMax});

  @override
  List<Object?> get props => [...super.props];

  @override
  PostsListState copyWith(
          {Status? status,
          CustomDioException? error,
          List<PostModel>? items,
          bool? hasReachedMax}) =>
      PostsListState(
          status: status ?? this.status,
          error: error ?? this.error,
          items: items ?? this.items,
          hasReachedMax: hasReachedMax ?? this.hasReachedMax);
}
