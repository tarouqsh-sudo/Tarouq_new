import 'package:animate_do/animate_do.dart' as animate;
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/local/post_card.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/model/post_list_model.dart';
import 'package:tarouq/app/features/post/view/post_detail_screen.dart';
import 'package:tarouq/app/features/profile/view/local/profile_header.dart';
import 'package:tarouq/app/features/profile/view/local/recharge_button.dart';
import 'package:tarouq/app/features/profile/view/local/reel_input.dart';
import 'package:tarouq/app/features/profile/view/local/statisics_details.dart';
import 'package:tarouq/app/features/profile/view/update_profile_screen.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';

import '../../../global/widgets/texts.dart';

class ProfileScreen extends StatefulWidget {
  static const String routeName = '/ProfileScreen';

  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool clipped = false;

  @override
  void initState() {
    super.initState();
    fetch();
  }

  Future<void> fetch() async {
    context.read<ProfileCubit>().fetchProfile();
    context.read<ProfileCubit>().fetchMyBlogs(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withNavBar: true,
      withAppbar: true,
      actionsAppBar: [
        IconButton(
          onPressed: () => context.go(UpdateProfileScreen.routeName),
          icon: SvgPicture.asset(AppAssets.edit2, width: 30, height: 30),
        ),
      ],
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          switch (state.profileStatus) {
            case Status.loading:
              return const Center(child: LoadingWidget());
            case Status.failed:
              return Center(
                  child: TryAgain(
                      error: state.profileError, onPressed: () => fetch()));
            case _:
              final isPoet = state.profile?.accountRole == 'poet';
              final profileState = state;
              return RefreshIndicator(
                onRefresh: () async => fetch(),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is ScrollEndNotification) {
                      final metrics = notification.metrics;
                      if (metrics.extentAfter < 100 &&
                          state.status == Status.loaded &&
                          !state.hasReachedMax) {
                        context
                            .read<ProfileCubit>()
                            .fetchMyBlogs(refresh: false);
                      }
                    }
                    return false;
                  },
                  child: animate.FadeInUp(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          ProfileHeader(
                              user: profileState.profile!, isPoet: isPoet),
                          StatisicsDetails(user: profileState.profile!),
                          if (isPoet)
                            Container(
                                padding: EdgeInsets.symmetric(
                                    vertical: 2.h, horizontal: 2.w),
                                width: 100.w,
                                child: Texts.small(
                                  profileState.profile!.poet?.biography ?? '',
                                )),
                          if (!isPoet) SizedBox(height: 2.h),
                          RechargeButton(
                              userDiamonds: profileState.profile!.diamonds),
                          ReelInput(image: state.profile!.image ?? ''),
                          animate.FadeInUp(
                            child: PaginatedList<PostModel>(
                              shrinkWrap: true,
                              customScrollHander: true,
                              physics: const NeverScrollableScrollPhysics(),
                              withScrollController: false,
                              state: state,
                              listType: PaginatedListType.grid,
                              onFetch: ({bool refresh = false}) async => context
                                  .read<ProfileCubit>()
                                  .fetchMyBlogs(refresh: refresh),
                              itemBuilder: (_, item, index) => PostCard(
                                item: item,
                                index: index,
                                onTap: () => context
                                    .go(PostDetailScreen.routeName, arguments: {
                                  'index': index,
                                  'isFollowing': false
                                }),
                              ),
                              loadingWidget: const ShimmerWidget(
                                  type: ShimmerType.grid, itemCount: 3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
          }
        },
      ),
    );
  }
}
