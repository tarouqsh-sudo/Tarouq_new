import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/post/cubit/post_cubit.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/post/view/create_post_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import 'package:tarouq/core/utils/sheet_util.dart';

class ReelMoreOptionsIcon extends StatelessWidget {
  const ReelMoreOptionsIcon(
      {super.key, required this.context, required this.post});
  final PostModel post;

  final BuildContext context;
  void _handleDelete() {
    AppDialogs.generalDialog(
      context,
      firstButtonFunc: () {
        context.pop();
        context.read<PostCubit>().deletePost(post.id);
      },
      secondButtonFunc: () => context.pop(),
      secondButtonText: 'الغاء',
      firstButtonText: 'حذف',
      contentText: 'هل انت متأكد من حذف المنشور',
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PostCubit, PostState>(
        listenWhen: (previous, current) =>
            previous.deletePostStatus != current.deletePostStatus,
        listener: (context, state) {
          state.deletePostStatus == Status.loading
              ? Loader.show()
              : Loader.dismiss();
          switch (state.deletePostStatus) {
            case Status.loaded:
              context
                  .read<ProfileCubit>()
                  .handlePostDelete(state.deletedPostId!);
              AppSnackbars.showSnackBar(
                  context, 'تم حذف المنشور بنجاح', Colors.green);
              context.pop();
              break;
            case Status.failed:
              AppDialogs.failedDialog(context, networkError: state.error);
              break;
            default:
          }
        },
        child: IconButton(
            icon: const Icon(CupertinoIcons.ellipsis_vertical,
                color: Colors.white),
            onPressed: () {
              showSheet(
                  context,
                  BottomSheet(
                    onClosing: () {},
                    builder: (BuildContext context) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(height: 2.h),
                          ListTile(
                            onTap: () => context.go(CreatePostScreen.routeName,
                                arguments: post),
                            title: Texts.xSmall('تعديل'),
                            leading: const Icon(Icons.edit),
                          ),
                          ListTile(
                            onTap: _handleDelete,
                            title: Texts.xSmall('حذف', color: Colors.red),
                            leading: const Icon(Icons.delete_outline,
                                color: Colors.red),
                          ),
                        ],
                      );
                    },
                  ));
            }));
  }
}
