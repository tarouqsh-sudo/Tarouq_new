import 'package:animate_do/animate_do.dart';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/home/view/drawer.dart';
import 'package:tarouq/app/features/home/view/local/home_slider.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/app/features/home/view/tabs/home_tab/local/groups.dart';
import 'package:tarouq/app/features/home/view/tabs/home_tab/local/special_poets.dart';
import 'package:tarouq/app/features/home/cubit/home_cubit.dart';
import 'package:tarouq/app/features/notifications/view/notification_screen.dart';
import 'package:tarouq/app/features/poets/cubit/poets_list_cubit.dart';
import 'package:tarouq/app/features/pool/view/pool_widgets.dart';
import 'package:tarouq/app/features/profile/view/profile_screen.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/our_appbar.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/app/global/widgets/notifications_bell.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with AutomaticKeepAliveClientMixin {
  bool isGridView2 = false;
  // final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    // _searchController.dispose();
    super.dispose();
  }

  // void _handleSearch(String query) {
  //   // Search in both counted lists
  //   context.read<GroupListCubit>().searchCountedGroups(query);
  //   context.read<PoetsListCubit>().searchCountedPoets(query);
  // }

  // void _clearSearch() {
  //   _searchController.clear();
  //   context.read<GroupListCubit>().searchCountedGroups('');
  //   context.read<PoetsListCubit>().searchCountedPoets('');
  // }

  @override
  bool get wantKeepAlive => true;
  @override
  void initState() {
    context.read<HomeCubit>().fetchBanner();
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
      // customAppbar: OurAppBar(
      //   automaticallyImplyLeading: false,
      //   leading: const DrawerButton(),
      //   currentTab: 'home',
      //   onSearch: _handleSearch,
      //   onClear: _clearSearch,
      //   controller: _searchController,
      // ),
      withAppbar: true,
      withGradientBackground: false,
      body: FadeInUp(
        child: RefreshIndicator(
          onRefresh: () async {
            context.read<HomeCubit>().fetchBanner();
            context.read<GroupListCubit>().fetchCountedItems();
            context.read<PoetsListCubit>().fetchCountedItems();
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(
                  child: HomeSlider(imageList: [
                'https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg',
                "https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg",
                "https://dfstudio-d420.kxcdn.com/wordpress/wp-content/uploads/2019/06/digital_camera_photo-1080x675.jpg"
              ])),
              const Groups(),
              // Matchmaking pool, for poets.
              const SliverToBoxAdapter(child: PoolHomeCard()),
              SpecialPoets(isGridView: isGridView2),
              SliverToBoxAdapter(child: SizedBox(height: 10.h)),
            ],
          ),
        ),
      ),
    );
  }
}
