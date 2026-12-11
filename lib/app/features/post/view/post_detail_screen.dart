import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:preload_page_view/preload_page_view.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/local/nav_bar.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/cubit/posts_list_cubit.dart';
import 'package:tarouq/app/features/post/cubit/post_cubit.dart';
import 'package:tarouq/app/features/post/local/post_comments_sheets.dart';
import 'package:tarouq/app/features/post/local/post_content.dart';
import 'package:tarouq/app/features/post/local/post_interactive_buttons.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_image.dart';

import '../local/reels_video_player.dart';

class PostDetailScreen extends StatefulWidget {
  static const routeName = '/PostDetailScreen';
  final int initialIndex;
  final bool isFollowing;
  final int? uid;
  const PostDetailScreen(
      {super.key,
      required this.initialIndex,
      required this.isFollowing,
      this.uid});
  @override
  _PostDetailScreenState createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late PreloadPageController _pageController;
  late bool isFollowing;
  bool get isMyPost => isFollowing == false && widget.uid == null;

  triggerVisitOnInit() {
    final state = isFollowing
        ? context.read<PostsListCubit>().state
        : context.read<ProfileCubit>().state;
    if (!isMyPost) {
      context.read<PostCubit>().visitPost(state.items[widget.initialIndex].id);
    }
  }

  @override
  void initState() {
    isFollowing = widget.isFollowing;
    _pageController = PreloadPageController(initialPage: widget.initialIndex);
    triggerVisitOnInit();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: const Navbar(backgroundColor: blackColor),
      body: isFollowing
          ? BlocBuilder<PostsListCubit, PostsListState>(
              builder: (context, state) => _buildPageView(state))
          : BlocBuilder<ProfileCubit, ProfileState>(
              builder: (context, state) => _buildPageView(state)),
    );
  }

  Widget _buildPageView(dynamic state) {
    return Stack(
      children: [
        if (state.status == Status.loading)
          const Center(child: LoadingWidget())
        else if (state.status == Status.failed)
          TryAgain(
            error: state.error,
            onPressed: () {
              isFollowing
                  ? context.read<PostsListCubit>().fetchPostsList(refresh: true)
                  : context.read<ProfileCubit>().fetchMyBlogs(refresh: true);
            },
          ),
        Visibility(
          visible: state.status == Status.loaded,
          child: PreloadPageView.builder(
              preloadPagesCount: 0,
              scrollDirection: Axis.vertical,
              controller: _pageController,
              onPageChanged: (index) {
                !isMyPost
                    ? context.read<PostCubit>().visitPost(state.items[index].id)
                    : null;
                isFollowing
                    ? context.read<PostsListCubit>().setCurrentIndex(index)
                    : context.read<ProfileCubit>().setCurrentIndex(index);
              },
              itemCount: state.items.length,
              itemBuilder: (BuildContext context, int index) {
                final post = state.items[index];
                return PostDetailView(post: post, isMyPost: isMyPost);
              }),
        ),
        Positioned(
          top: 4.h,
          child: SizedBox(
            width: 100.w,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () => context.pop(),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: SvgPicture.asset(
                          AppAssets.backIcon,
                          width: 30,
                          height: 30,
                        ),
                      ),
                    ),
                  ),
                ),
                Visibility(
                  visible: widget.uid == null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () => setState(() {
                          isFollowing = true;
                          context
                              .read<PostsListCubit>()
                              .fetchPostsList(refresh: true);
                        }),
                        child: Texts.headlineSmall("متابعة",
                            color:
                                isFollowing ? Colors.white : primaryGrayColor),
                      ),
                      SizedBox(
                          height: 2.h,
                          child: const VerticalDivider(
                              thickness: 2, color: Colors.grey)),
                      GestureDetector(
                        onTap: () async =>
                            await context.isGuestUser() ??
                            setState(() {
                              isFollowing = false;
                              context
                                  .read<ProfileCubit>()
                                  .fetchMyBlogs(refresh: true);
                            }),
                        child: Texts.headlineSmall("لك انت",
                            color:
                                !isFollowing ? Colors.white : primaryGrayColor),
                      ),
                    ],
                  ),
                ),
                IconButton(onPressed: () => {}, icon: const SizedBox.shrink())
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class PostDetailView extends StatelessWidget {
  final PostModel post;
  final bool isMyPost;
  const PostDetailView({super.key, required this.post, this.isMyPost = false});
  static const double reelsAspectRatio = 9 / 16;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(color: Colors.black),
        Center(
          child: post.mediaType == BlogModelMediaType.video
              ? SizedBox(
                  width: 100.w,
                  child: AspectRatio(
                      aspectRatio: reelsAspectRatio,
                      child: ReelsVideoPlayer(url: post.media)),
                )
              : AspectRatio(
                  aspectRatio: reelsAspectRatio,
                  child: AppCachedImage(
                      url: post.media, radius: 0, fit: BoxFit.cover),
                ),
        ),
        PostInteractiveButtons(post: post, isMyPost: isMyPost),
        PostContent(post: post),
      ],
    );
  }
}
