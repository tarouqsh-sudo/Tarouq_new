import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/followers_and_following/cubit/followers_and_following_cubit.dart';
import 'package:tarouq/app/features/followers_and_following/model/followers_and_following_model.dart';
import 'package:tarouq/app/features/followers_and_following/view/local/follow_card.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/follow_button.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/app/global/widgets/our_appbar.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/app_image.dart';

class FollowersAndFollowingScreen extends StatefulWidget {
  final int tabIndex;
  final int? uid;
  static const String routeName = '/FollowersAndFollowingScreen';
  const FollowersAndFollowingScreen(
      {super.key, required this.tabIndex, this.uid});

  @override
  State<FollowersAndFollowingScreen> createState() =>
      _FollowersAndFollowingScreenState();
}

class _FollowersAndFollowingScreenState
    extends State<FollowersAndFollowingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int currentIndex = 0;
  @override
  void initState() {
    super.initState();
    currentIndex = widget.tabIndex;
    _tabController =
        TabController(length: 2, vsync: this, initialIndex: currentIndex);
    context
        .read<FollowersAndFollowingCubit>()
        .getFollowers(refresh: true, type: 'accepted', uid: widget.uid);
    context.read<FollowersAndFollowingCubit>().getFollowing(
        refresh: true,
        uid: widget.uid,
        type: widget.uid == null ? 'all' : 'accepted');

    _tabController.addListener(() {
      setState(() {
        currentIndex = _tabController.index;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      customAppbar: const OurAppBar(),
      withNavBar: true,
      withAppbar: true,
      withGradientBackground: false,
      body: Column(
        children: [
          TabBar(
              controller: _tabController,
              indicatorColor: primaryColor,
              labelColor: primaryColor,
              unselectedLabelColor: Colors.grey,
              tabs: const [Tab(text: 'المتابعين'), Tab(text: 'المتابعة')]),
          Expanded(
            child: BlocBuilder<FollowersAndFollowingCubit,
                FollowersAndFollowingState>(
              builder: (context, state) {
                return PaginatedList<FollowingDetail>(
                  withRefresh: true,
                  physics: const AlwaysScrollableScrollPhysics(),
                  state: currentIndex == 0
                      ? state.followersState
                      : state.followingState,
                  onFetch: ({bool refresh = false}) {
                    if (currentIndex == 0) {
                      return context
                          .read<FollowersAndFollowingCubit>()
                          .getFollowers(
                              refresh: true, type: 'accepted', uid: widget.uid);
                    } else {
                      return context
                          .read<FollowersAndFollowingCubit>()
                          .getFollowing(
                              refresh: true,
                              uid: widget.uid,
                              type: widget.uid == null ? 'all' : 'accepted');
                    }
                  },
                  itemBuilder: (_, followDetail, index) => FollowCard(
                      currentIndex: currentIndex,
                      followDetail: followDetail,
                      isMyProfile: widget.uid == null ? true : false),
                  loadingWidget: FadeInUp(
                      child: ShimmerWidget(
                          type: ShimmerType.listTile,
                          width: 70.w,
                          height: 15.h)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
