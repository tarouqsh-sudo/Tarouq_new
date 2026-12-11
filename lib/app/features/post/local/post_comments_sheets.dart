import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/auth/cubits/auth_cubit/auth_cubit.dart';
import 'package:tarouq/app/features/post/cubit/post_cubit.dart';
import 'package:tarouq/app/features/post/local/comment_card.dart';
import 'package:tarouq/app/features/post/model/post_comments_model.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/global/widgets/bottom_sheet_input_field.dart';

import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/base_states/base_states.dart';

class PostCommentsBottomSheet extends StatefulWidget {
  final PostModel post;
  const PostCommentsBottomSheet({super.key, required this.post});

  @override
  State<PostCommentsBottomSheet> createState() =>
      _PostCommentsBottomSheetState();
}

class _PostCommentsBottomSheetState extends State<PostCommentsBottomSheet> {
  TextEditingController commentCTRl = TextEditingController();

  initstate() {
    context.read<PostCubit>().fetchPostComments(postId: widget.post.id);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, controller) {
        return AnimatedPadding(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color.fromRGBO(172, 198, 196, 0.01).withOpacity(.1),
                  const Color(0xff135D59).withOpacity(0.5),
                ],
              ),
            ),
            child: BlocConsumer<PostCubit, PostState>(
              listenWhen: (previous, current) =>
                  previous.deleteCommentStatus != current.deleteCommentStatus ||
                  previous.addCommentStatus != current.addCommentStatus,
              listener: (context, state) {
                switch (state.deleteCommentStatus) {
                  case Status.loaded:
                    setState(() {
                      widget.post.commentsCount--;
                    });
                    break;
                  case Status.failed:
                    setState(() {
                      widget.post.commentsCount++;
                    });
                    break;
                  default:
                }
                switch (state.addCommentStatus) {
                  case Status.loaded:
                    FocusManager.instance.primaryFocus?.unfocus();
                    break;
                  case Status.failed:
                    setState(() {
                      widget.post.commentsCount--;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('حدث خطأ في اضافة تعليق'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    break;
                  default:
                }
              },
              builder: (context, state) {
                return Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 2.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Texts.medium('التعليقات'),
                          Expanded(
                            child: PaginatedList<CommentData>(
                              withRefresh: false,
                              state: state,
                              listType: PaginatedListType.vertical,
                              onFetch: ({bool refresh = false}) async => context
                                  .read<PostCubit>()
                                  .fetchPostComments(
                                      postId: widget.post.id, refresh: refresh),
                              itemBuilder: (_, item, index) => CommentCard(
                                  item: item, postId: widget.post.id),
                              loadingWidget: ShimmerWidget(
                                  type: ShimmerType.listTile,
                                  itemCount: 10,
                                  height: 10.h,
                                  width: 100.w),
                            ),
                          ),
                          SizedBox(height: 10.h),
                        ],
                      ),
                    ),
                    if (context.read<AppWrapperCubit>().state.userState ==
                        UserState.userAuthenticated)
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: BottomSheetInputField(
                            buttonOnPressed: () {
                              if (commentCTRl.text.isNotEmpty) {
                                FocusManager.instance.primaryFocus?.unfocus();
                                context.read<PostCubit>().addComment(
                                    widget.post.id, commentCTRl.text);
                                commentCTRl.clear();
                                setState(() {
                                  widget.post.commentsCount++;
                                });
                              }
                            },
                            buttonTitle: 'ارسال',
                            placeholder: 'اضف تعليق هنا',
                            controller: commentCTRl),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
