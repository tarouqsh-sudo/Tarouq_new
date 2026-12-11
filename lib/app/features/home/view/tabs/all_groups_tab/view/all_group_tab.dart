import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/drawer.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/shimmer_loading.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/secure/secure_storage.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import '../../../../../../../core/styles/style.dart';
import '../../../../../../global/widgets/custom_scaffold.dart';
import '../../../../../../global/widgets/our_appbar.dart';
import '../../../../../../global/widgets/texts.dart';
import '../../../../../group/models/group_model.dart';
import '../local/group_card.dart';

class AllGroupsTab extends StatefulWidget {
  const AllGroupsTab({super.key});

  @override
  State<AllGroupsTab> createState() => _AllGroupsTabState();
}

class _AllGroupsTabState extends State<AllGroupsTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearch(String query) {
    context.read<GroupListCubit>().searchGroups(query);
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<GroupListCubit>().searchGroups('');
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    context.read<GroupListCubit>().fetchGroupList(refresh: true);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CustomScaffold(
      isOutsideHome: false,
      drawer: const CustomDrawer(),
      customAppbar: OurAppBar(
        automaticallyImplyLeading: false,
        leading: const DrawerButton(),
        currentTab: 'groups',
        onSearch: _handleSearch,
        onClear: _clearSearch,
        controller: _searchController,
      ),
      withNavBar: false,
      withAppbar: true,
      withGradientBackground: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                BlocBuilder<GroupListCubit, GroupListState>(
                  buildWhen: (previous, current) =>
                      previous.showMyGroups != current.showMyGroups,
                  builder: (context, state) {
                    return Texts.headlineLarge(
                        state.showMyGroups
                            ? "ساحات المحاورة الخاصة بي"
                            : "جميع ساحات المحاورة",
                        color: primaryColor);
                  },
                ),
                BlocBuilder<GroupListCubit, GroupListState>(
                  buildWhen: (previous, current) =>
                      previous.showMyGroups != current.showMyGroups ||
                      previous.status != current.status,
                  builder: (context, state) {
                    final bool isLoading = state.status == Status.loading;
                    return Row(
                      children: [
                        if (context.read<ProfileCubit>().getCachedUser() !=
                            null)
                          SizedBox(
                            height: 3.h,
                            child: Switch(
                              padding: EdgeInsets.all(0),
                              value: state.showMyGroups,
                              activeColor: primaryColor,
                              onChanged: isLoading
                                  ? null
                                  : (value) {
                                      context
                                          .read<GroupListCubit>()
                                          .toggleMyGroups(value);
                                    },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<GroupListCubit, GroupListState>(
              builder: (context, state) {
                return PaginatedList<GroupModel>(
                  physics: const AlwaysScrollableScrollPhysics(),
                  state: state,
                  onFetch: ({bool refresh = false}) => context
                      .read<GroupListCubit>()
                      .fetchGroupList(refresh: refresh),
                  itemBuilder: (_, item, index) =>
                      GroupCard(group: item, index: index),
                  loadingWidget: FadeInUp(
                    child: ShimmerWidget(
                        type: ShimmerType.verticalList,
                        width: 70.w,
                        height: 15.h),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
