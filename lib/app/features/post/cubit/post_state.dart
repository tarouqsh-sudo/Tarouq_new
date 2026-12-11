part of 'post_cubit.dart';

enum LikeStatus { initial, loading, added, deleted, failed }

class PostState extends PaginatedState<CommentData> {
  final int? currentCommentId;
  final int? currentUserId;
  final Status postStatus;
  final Status createOrUpdatePostStatus;
  final PostModel? updatedPost;
  final Status deletePostStatus;
  final int? deletedPostId;
  final Status addCommentStatus;
  final Status deleteCommentStatus;
  final LikeStatus likeStatus;
  final LikeStatus likeOnCommentStatus;
  final PostModel? post;

  const PostState({
    this.currentUserId,
    this.currentCommentId,
    this.postStatus = Status.initial,
    this.createOrUpdatePostStatus = Status.initial,
    this.updatedPost,
    this.deletePostStatus = Status.initial,
    this.deletedPostId,
    this.addCommentStatus = Status.initial,
    this.deleteCommentStatus = Status.initial,
    this.likeStatus = LikeStatus.initial,
    this.likeOnCommentStatus = LikeStatus.initial,
    this.post,
    super.status,
    super.error,
    super.items,
    super.hasReachedMax,
  });

  @override
  PostState copyWith({
    int? currentUserId,
    int? currentCommentId,
    Status? postStatus,
    Status? createOrUpdatePostStatus,
    PostModel? updatedPost,
    Status? deletePostStatus,
    int? deletedPostId,
    Status? addCommentStatus,
    Status? deleteCommentStatus,
    LikeStatus? likeStatus,
    LikeStatus? likeOnCommentStatus,
    PostModel? post,
    Status? status,
    CustomDioException? error,
    List<CommentData>? items,
    bool? hasReachedMax,
  }) {
    return PostState(
      currentUserId: currentUserId ?? this.currentUserId,
      currentCommentId: currentCommentId ?? this.currentCommentId,
      postStatus: postStatus ?? this.postStatus,
      createOrUpdatePostStatus:
          createOrUpdatePostStatus ?? this.createOrUpdatePostStatus,
      updatedPost: updatedPost ?? this.updatedPost,
      deletedPostId: deletedPostId ?? this.deletedPostId,
      deletePostStatus: deletePostStatus ?? this.deletePostStatus,
      addCommentStatus: addCommentStatus ?? this.addCommentStatus,
      deleteCommentStatus: deleteCommentStatus ?? this.deleteCommentStatus,
      likeStatus: likeStatus ?? this.likeStatus,
      likeOnCommentStatus: likeOnCommentStatus ?? this.likeOnCommentStatus,
      post: post ?? this.post,
      status: status ?? this.status,
      error: error ?? this.error,
      items: items ?? this.items,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
    );
  }

  @override
  List<Object?> get props => [
        ...super.props,
        postStatus,
        addCommentStatus,
        createOrUpdatePostStatus,
        updatedPost,
        deletePostStatus,
        deletedPostId,
        deleteCommentStatus,
        likeStatus,
        likeOnCommentStatus,
        post,
        currentCommentId,
        currentUserId
      ];

  @override
  String toString() {
    return 'PostState: { items: ${items.length}, status: $status, postStatus: $postStatus,createOrUpdatePostStatus: $createOrUpdatePostStatus,updatedPost:$updatedPost, deletePostStatus: $deletePostStatus, deletedPostId:$deletedPostId, addCommentStatus: $addCommentStatus, deleteCommentStatus: $deleteCommentStatus, likeStatus: $likeStatus, likeOnCommentStatus: $likeOnCommentStatus, currentCommentId: $currentCommentId, currentUserId: $currentUserId, ${super.toString()} }';
  }
}
