import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/view/auth_redirect_screen.dart';
import 'package:tarouq/app/features/followers_and_following/cubit/followers_and_following_cubit.dart';
import 'package:tarouq/app/features/profile/view/user_detail_screen.dart';
import 'package:tarouq/app/global/widgets/card_with_buttons.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/date_util.dart';

class FollowersNotifcationsTab extends StatefulWidget {
  const FollowersNotifcationsTab({super.key});

  @override
  State<FollowersNotifcationsTab> createState() =>
      _FollowersNotifcationsTabState();
}

class _FollowersNotifcationsTabState extends State<FollowersNotifcationsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocBuilder<FollowersAndFollowingCubit, FollowersAndFollowingState>(
      builder: (context, state) {
        return PaginatedList(
          physics: AlwaysScrollableScrollPhysics(),
          state: state.followersState,
          withRefresh: true,
          onFetch: ({bool refresh = false}) => context
              .read<FollowersAndFollowingCubit>()
              .getFollowers(refresh: refresh, type: 'pending'),
          itemBuilder: (_, followDetail, index) => GestureDetector(
            onTap: () => context.go(UserDetailScreen.routeName,
                arguments: followDetail.user.id),
            child: CardWithButtons(
              title: 'طلب متابعة',
              subtitle: '${followDetail.user.name} قدم لك طلب متابعة',
              subtitleFontFamily: AppConstants.appfontFamily2,
              imageUrl: followDetail.user.image ?? '',
              // 38a: the online dot for everyone.
              presenceUserId: followDetail.user.id.toString(),
              initialOnline: followDetail.user.isOnline,
              thirdLineWidget: switch (followDetail.status) {
                FollowStatus.pending => Row(
                    children: [
                      SmallButton(
                        title: 'رفض',
                        onPressed: () => context
                            .read<FollowersAndFollowingCubit>()
                            .handleFollowRequest(followDetail.user.id, false),
                        primaryStyle: false,
                      ),
                      SizedBox(width: 2.w),
                      SmallButton(
                        title: 'قبول',
                        onPressed: () => context
                            .read<FollowersAndFollowingCubit>()
                            .handleFollowRequest(followDetail.user.id, true),
                      ),
                    ],
                  ),
                FollowStatus.accepted => SmallButton(
                    title: 'تم قبول طلب المتابعة',
                    onPressed: () => (),
                    primaryStyle: false,
                    withBorder: true,
                  ),
                _ => SmallButton(
                    title: 'تم رفض طلب المتابعة',
                    onPressed: () => (),
                    primaryStyle: false,
                    withBorder: true,
                  ),
              },
              trailing: Texts.small(
                getTimeAgo(followDetail.createdAt),
                fontFamily: AppConstants.appfontFamily2,
              ),
            ),
          ),
        );
      },
    );
  }
}
