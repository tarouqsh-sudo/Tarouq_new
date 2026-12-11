import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/local/home_slider.dart';
import 'package:tarouq/app/features/home/view/drawer.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/cubit/posts_list_cubit.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/local/post_card.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/model/post_list_model.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/post/view/post_detail_screen.dart';
import 'package:tarouq/app/features/profile/view/profile_screen.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/our_appbar.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/app/global/widgets/notifications_bell.dart';

class PostsTab extends StatefulWidget {
  const PostsTab({super.key});

  @override
  State<PostsTab> createState() => _PostsTabState();
}

class _PostsTabState extends State<PostsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final scrollController = ScrollController();

  @override
  void initState() {
    context.read<PostsListCubit>().fetchPostsList(refresh: true);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CustomScaffold(
      isOutsideHome: false,
      drawer: const CustomDrawer(),
      actionsAppBar: [
        SizedBox(width: 1.w),
        CircleAvatar(
          radius: 15,
          child: IconButton(
            padding: EdgeInsets.zero,
            onPressed: () async =>
                await context.isGuestUser() ??
                context.go(NotificationScreen.routeName),
            icon: const NotificationsBellIcon(),
          ),
        ),
        SizedBox(width: 2.w),
        CircleAvatar(
          radius: 15,
          child: IconButton(
            padding: EdgeInsets.zero,
            onPressed: () async =>
                await context.isGuestUser() ??
                context.go(ProfileScreen.routeName),
            icon: const Icon(Icons.person_outline_outlined, size: 20),
          ),
        ),
        SizedBox(width: 2.w),
      ],
      // customAppbar: const OurAppBar(
      //   automaticallyImplyLeading: false,
      //   leading: DrawerButton(),
      // ),
      withAppbar: true,
      withGradientBackground: false,
      body: BlocBuilder<PostsListCubit, PostsListState>(
        builder: (context, state) {
          return PaginatedList<PostModel>(
            scrollController: scrollController,
            state: state,
            physics: const AlwaysScrollableScrollPhysics(),
            listType: PaginatedListType.grid,
            headerWidget: const HomeSlider(
              imageList: [
                'https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg',
                "https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg",
                "https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg"
              ],
            ),
            onFetch: ({bool refresh = false}) async =>
                context.read<PostsListCubit>().fetchPostsList(refresh: refresh),
            itemBuilder: (_, item, index) => PostCard(
              item: item,
              index: index,
              onTap: () => context.go(PostDetailScreen.routeName,
                  arguments: {'index': index, 'isFollowing': true}),
            ),
            loadingWidget: const ShimmerWidget(
                type: ShimmerType.gridWithBanner, itemCount: 12),
          );
        },
      ),
    );
  }
}
