import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/cubit/home_cubit.dart';
import 'package:tarouq/app/features/home/view/local/section_title.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/app/features/home/view/tabs/home_tab/local/horizontal_group_list_item.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/app/global/widgets/try_again.dart';
import 'package:tarouq/core/base_states/base_states.dart';

class Groups extends StatefulWidget {
  const Groups({super.key});

  @override
  State<Groups> createState() => _GroupsState();
}

class _GroupsState extends State<Groups> {
  bool isGridView = false;
  @override
  void initState() {
    fetch();
    super.initState();
  }

  fetch() => context.read<GroupListCubit>().fetchCountedItems();

  @override
  Widget build(BuildContext context) {
    return SliverList.list(
      children: [
        SectionTitle(
            onPressed: () =>
                context.read<HomeCubit>().dashboardCTRL.jumpToPage(2),
            title: 'ساحات المحاورة'),
        BlocBuilder<GroupListCubit, GroupListState>(
          builder: (context, state) {
            return ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 33.h),
                child: switch (state.countedItemsStatus) {
                  Status.loading =>
                    const ShimmerWidget(type: ShimmerType.horizontalList),
                  Status.failed =>
                    TryAgain(error: state.error, onPressed: () => fetch()),
                  _ => state.countedItems!.isEmpty
                      ? const Center(child: Text('لا يوجد عناصر لعرضها حاليا'))
                      : ListView.builder(
                          shrinkWrap: true,
                          scrollDirection: Axis.horizontal,
                          itemCount: state.countedItems!.length,
                          itemBuilder: (cntext, index) {
                            return Padding(
                                padding: index == 0
                                    ? EdgeInsets.only(right: 2.w)
                                    : EdgeInsets.zero,
                                child: HorizontalGroupListItem(
                                    state.countedItems![index]));
                          },
                        ),
                });
          },
        )
      ],
    );
  }
}
