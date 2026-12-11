import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/app/features/home/view/drawer.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/cubit/group_list_cubit.dart';
import 'package:tarouq/app/features/home/view/tabs/all_groups_tab/view/all_group_tab.dart';
import 'package:tarouq/app/features/home/view/tabs/posts_tab/posts_tab.dart';
import 'package:tarouq/app/features/home/view/tabs/home_tab/home_tab.dart';
import 'package:tarouq/app/features/home/view/tabs/account_setting/account_setting_tab.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import '../cubit/home_cubit.dart';
import 'package:tarouq/core/notifications/firebase_notification.dart';

class HomeWrapper extends StatefulWidget {
  final int? initialIndex;
  static const String routeName = '/HomeWrapper';

  const HomeWrapper({super.key, this.initialIndex = 0});

  @override
  State<HomeWrapper> createState() => _HomeWrapperState();
}

class _HomeWrapperState extends State<HomeWrapper>
    with SingleTickerProviderStateMixin {
  PageController? pageController;
  late int currentTab;
  List<Widget> _tabs = [];

  @override
  void initState() {
    init();
    super.initState();
    // Open a push the user tapped while the app was starting.
    WidgetsBinding.instance
        .addPostFrameCallback((_) => FcmNotification.homeReady());
  }

  init() {
    currentTab = widget.initialIndex ?? 0;
    pageController = PageController(initialPage: currentTab);
    context.read<HomeCubit>().dashboardCTRLInit(pageController!);
    _tabs = [
      const HomeTab(),
      const PostsTab(),
      const AllGroupsTab(),
      const AccountSettingTab(),
    ];
  }

  void _selectTab(int value) async {
    setState(() {
      currentTab = value;
      pageController!.jumpToPage(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isCurrent = ModalRoute.of(context)!.isCurrent;
    return WillPopScope(
      onWillPop: () async {
        if (currentTab != 0) {
          pageController!.jumpToPage(0);
          return false;
        }
        return true;
      },
      child: BlocListener<GroupCubit, GroupState>(
        listenWhen: (previous, current) =>
            previous.joinGroupStatus != current.joinGroupStatus && isCurrent,
        listener: (context, state) {
          log('listen from homeWrapperr $isCurrent');
          state.joinGroupStatus == Status.loading
              ? Loader.show()
              : Loader.dismiss();
          if (state.joinGroupStatus == Status.loaded) {
            AppSnackbars.showSnackBar(
                context, "تم الانضمام بنجاح", primaryColor);
            // Update the group list after successful join
            context
                .read<GroupListCubit>()
                .updateGroupJoinStatus(state.joiningGroupId!, true);
            context.go(GroupScreen.routeName, arguments: state.joiningGroupId);
          } else if (state.joinGroupStatus == Status.failed) {
            AppDialogs.failedDialog(context, networkError: state.e);
          }
        },
        child: CustomScaffold(
          body: PageView(
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: _selectTab,
              controller: pageController,
              children: _tabs),
          withNavBar: true,
          isOutsideHome: false,
          selectedNavbarIndex: currentTab,
          navbarOnTap: _selectTab,
          withBackground: false,
          resizeToAvoidBottomInset: false,
        ),
      ),
    );
  }
}
