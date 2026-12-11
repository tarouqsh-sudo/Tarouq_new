import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/local/section_title.dart';
import 'package:tarouq/app/features/poets/cubit/poets_list_cubit.dart';
import 'package:tarouq/app/features/poets/view/all_poets_screen.dart';
import 'package:tarouq/app/features/profile/utils/open_profile.dart';
import 'package:tarouq/app/global/widgets/card_with_buttons.dart';
import 'package:tarouq/app/global/widgets/follow_button.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/small_button.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';

class SpecialPoets extends StatefulWidget {
  final bool isGridView;
  const SpecialPoets({super.key, required this.isGridView});

  @override
  State<SpecialPoets> createState() => _SpecialPoetsState();
}

class _SpecialPoetsState extends State<SpecialPoets> {
  @override
  void initState() {
    fetch();
    super.initState();
  }

  fetch() => context.read<PoetsListCubit>().fetchCountedItems();

  @override
  Widget build(BuildContext context) {
    return SliverList.list(
      children: [
        SectionTitle(
          title: 'الشعراء المميزين',
          onPressed: () => context.go(AllPoetsScreen.routeName),
        ),
        BlocBuilder<PoetsListCubit, PoetsListState>(
          builder: (context, state) {
            return switch (state.countedItemsStatus) {
              Status.loading => FadeInUp(
                  delay: const Duration(milliseconds: 500),
                  child: ShimmerWidget(
                    type: ShimmerType.verticalList,
                    width: 100.w,
                    height: 13.h,
                  )),
              Status.failed => TryAgain(
                  error: state.error,
                  onPressed: () => fetch(),
                ),
              _ => state.countedItems?.isEmpty ?? true
                  ? Padding(
                    padding:  EdgeInsets.only(top: 10.h),
                    child: const Center(child: Text('لا يوجد عناصر لعرضها حاليا')),
                  )
                  : ListView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      itemCount: state.countedItems?.length ?? 0,
                      itemBuilder: (BuildContext context, int index) {
                        final user = state.countedItems![index];
                        return CardWithButtons(
                          title: user.name,
                          username: user.username,
                          subtitle: user.poet!.biography ?? '',
                          imageUrl: user.image ?? '',
                          // The green dot while the poet is online, as on
                          // the all-poets screen.
                          presenceUserId: user.id.toString(),
                          initialOnline: user.isOnline,
                          subtitleColor: primaryColor,
                          withMask: true,
                          // The picture and the name open the profile too.
                          onTap: () => openUserProfile(context, user.id),
                          thirdLineWidget: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 2.w),
                            child: Row(
                              children: [
                                SmallButton(
                                    withBorder: true,
                                    title: 'عرض الملف الشخصي',
                                    onPressed: () =>
                                        openUserProfile(context, user.id),
                                    primaryStyle: false),
                                const Spacer(),
                                FollowButton(
                                    onPressed: () {
                                      context
                                          .read<PoetsListCubit>()
                                          .toggleFollow(user.id,
                                              isPaginated: false);
                                    },
                                    followStatus: user.status!),
                              ],
                            ),
                          ),
                        );
                      }),
            };
          },
        ),
      ],
    );
  }
}
