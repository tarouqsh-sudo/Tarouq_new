import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/cubits/app_wrapper_cubit/app_wrapper_cubit.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/post/cubit/post_cubit.dart';
import 'package:tarouq/app/features/post/model/post_comments_model.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/date_util.dart';

class CommentCard extends StatelessWidget {
  const CommentCard({super.key, required this.item, required this.postId});
  final CommentData item;
  final int postId;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Divider(
            color: secondaryGrayColor.withOpacity(0.5),
            endIndent: 1.w,
            indent: 1.w),
        Card(
          elevation: 0,
          color: Colors.transparent,
          margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.only(left: 2.w),
                //isThreeLine: true,
                // The picture and the name open the commenter's profile.
                leading: GestureDetector(
                  onTap: () => openUserProfile(context, item.userId),
                  child: AppCachedImage(url: item.userImage, isCircular: true),
                ),
                title: InkWell(
                  onTap: () => openUserProfile(context, item.userId),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Texts.headlineMedium(item.userName, color: primaryColor),
                      SizedBox(width: 2.w),
                      Texts.xSmall(
                        getTimeAgo(item.createdAt),
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
                trailing: Visibility(
                  visible: context.read<AppWrapperCubit>().state.userState ==
                      UserState.userAuthenticated,
                  child: BlocBuilder<PostCubit, PostState>(
                    builder: (context, state) {
                      if (item.userId == state.currentUserId) {
                        return IconButton(
                          icon: const Icon(CupertinoIcons.delete,
                              size: 25, color: blackColor),
                          onPressed: () {
                            context
                                .read<PostCubit>()
                                .removeComment(postId, item.id);
                          },
                        );
                      }
                      return IconButton(
                        icon: Icon(
                          item.likeStatus == true
                              ? Icons.thumb_up
                              : Icons.thumb_up_alt_outlined,
                          size: 25,
                          color: item.likeStatus == true
                              ? primaryColor
                              : secondaryGrayColor,
                        ),
                        onPressed: () =>
                            context.read<PostCubit>().likeOnComment(
                                  item.id,
                                  isDelete: item.likeStatus == true,
                                ),
                      );
                    },
                  ),
                ),
              ),
              Texts.small(item.content, color: blackColor),
              Texts.xSmall(
                "${item.likeCount.toString()} اعجابات",
                color: secondaryGrayColor,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
