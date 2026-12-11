import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/local/post_card.dart';
import 'package:tarouq/app/features/post/model/post_model.dart';
import 'package:tarouq/app/features/post/view/post_detail_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/profile/view/local/profile_header.dart';
import 'package:tarouq/app/features/profile/view/local/statisics_details.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';

class UserDetailScreen extends StatefulWidget {
  final int userId;
  static const String routeName = '/UserDetailScreen';
  const UserDetailScreen({super.key, required this.userId});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  @override
  void initState() {
    fetch();

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      withNavBar: true,
      withAppbar: true,
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          switch (state.remoteUserStatus) {
            case Status.loading:
              return const Center(child: LoadingWidget());
            case Status.failed:
              return Center(
                  child: TryAgain(
                      error: state.profileError, onPressed: () => fetch()));
            case _:
              final isPoet = state.remoteUserProile?.accountRole == 'poet';
              final profileState = state;
              return RefreshIndicator(
                onRefresh: () async => fetch(),
                child: NotificationListener(
                  onNotification: (notification) {
                    if (notification is ScrollEndNotification) {
                      final metrics = notification.metrics;
                      if (metrics.extentAfter < 100 &&
                          state.status == Status.loaded &&
                          !state.hasReachedMax) {
                        context
                            .read<ProfileCubit>()
                            .fetchMyBlogs(uid: widget.userId);
                      }
                    }
                    return false;
                  },
                  child: FadeInUp(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        children: [
                          ProfileHeader(
                              isMyProfile: false,
                              user: profileState.remoteUserProile!,
                              isPoet: isPoet),
                          StatisicsDetails(
                              user: profileState.remoteUserProile!,
                              isMyProfile: false),
                          if (isPoet)
                            Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 2.w, vertical: 2.h),
                                width: 100.w,
                                child: Texts.small(
                                  profileState
                                          .remoteUserProile!.poet?.biography ??
                                      '',
                                )),
                          FadeInUp(
                            child: PaginatedList<PostModel>(
                              shrinkWrap: true,
                              customScrollHander: true,
                              physics: const NeverScrollableScrollPhysics(),
                              withScrollController: false,
                              withRefresh: false,
                              state: state,
                              listType: PaginatedListType.grid,
                              onFetch: ({bool refresh = false}) async => context
                                  .read<ProfileCubit>()
                                  .fetchMyBlogs(uid: widget.userId),
                              itemBuilder: (_, item, index) => PostCard(
                                item: item,
                                index: index,
                                onTap: () => context
                                    .go(PostDetailScreen.routeName, arguments: {
                                  'index': index,
                                  'isFollowing': false,
                                  'uid': widget.userId
                                }),
                              ),
                              emptyWidget: const SizedBox.shrink(),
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

  fetch() async {
    context.read<ProfileCubit>().fetchUserDetail(widget.userId);
    context
        .read<ProfileCubit>()
        .fetchMyBlogs(refresh: true, uid: widget.userId);
  }
}
