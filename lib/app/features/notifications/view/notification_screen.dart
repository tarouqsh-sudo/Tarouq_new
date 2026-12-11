import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/followers_and_following/cubit/followers_and_following_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/invite_notification_tab/cubit/invite_notification_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/invite_notification_tab/view/invite_notifications_tab.dart';
import 'package:tarouq/app/features/notifications/view/tabs/followers_notifcations_tab.dart';
import 'package:tarouq/app/features/notifications/view/tabs/poet_request_tab/cubit/poet_request_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/poet_request_tab/view/poet_request_tab.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/system_notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/view/tabs/all_notifications_tab.dart';
import 'package:tarouq/app/features/notifications/view/tabs/system_notifications_tab.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

class NotificationScreen extends StatefulWidget {
  final int? initialIndex;
  static const String routeName = '/NotificationScreen';

  static const int allTab = 0;
  static const int joinRequestsTab = 1;
  static const int invitationsTab = 2;
  static const int followersTab = 3;

  /// 44a: the notifications an admin sends from the dashboard.
  static const int systemTab = 4;

  const NotificationScreen({super.key, this.initialIndex});

  /// Switches to a tab and reloads it (a tapped notification).
  static Function(int)? refreshNotificationTab;

  /// Reloads a tab without switching to it (a push in the foreground).
  static Function(int)? reloadTab;

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    NotificationScreen.refreshNotificationTab = (int tabIndex) {
      if (!mounted) return;
      _tabController.animateTo(tabIndex);
      _reload(tabIndex);
    };
    NotificationScreen.reloadTab = (int tabIndex) {
      if (mounted) _reload(tabIndex);
    };
    context
        .read<InviteNotificationCubit>()
        .fetchInvitesNotifications(refresh: true);
    context
        .read<FollowersAndFollowingCubit>()
        .getFollowers(refresh: true, type: 'pending');
    context.read<PoetRequestCubit>().fetchPoetRequests(refresh: true);
    // The System tab's badge (44a) is up to date.
    context.read<NotificationsCubit>().refreshUnread();
    super.initState();
    _tabController = TabController(
        length: 5, vsync: this, initialIndex: widget.initialIndex ?? 0);
  }

  void _reload(int tabIndex) {
    switch (tabIndex) {
      case NotificationScreen.allTab:
        context.read<NotificationsCubit>().fetch(refresh: true);
        break;
      case NotificationScreen.joinRequestsTab:
        context.read<PoetRequestCubit>().fetchPoetRequests(refresh: true);
        break;
      case NotificationScreen.invitationsTab:
        context
            .read<InviteNotificationCubit>()
            .fetchInvitesNotifications(refresh: true);
        break;
      case NotificationScreen.followersTab:
        context
            .read<FollowersAndFollowingCubit>()
            .getFollowers(refresh: true, type: 'pending');
        break;
      case NotificationScreen.systemTab:
        context.read<SystemNotificationsCubit>().fetch(refresh: true);
        break;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    NotificationScreen.refreshNotificationTab = null;
    NotificationScreen.reloadTab = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      titleAppbar: 'الإشعارات',
      actionsAppBar: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          child: Image.asset(AppAssets.appLogo),
        )
      ],
      bottom: TabBar(
        dividerColor: Colors.transparent,
        controller: _tabController,
        labelPadding: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorPadding: EdgeInsets.zero,
        unselectedLabelColor: sevenColor,
        tabs: [
          const Tab(text: 'الكل'),
          const Tab(text: 'طلبات الانضمام'),
          const Tab(text: 'الدعوات'),
          const Tab(text: 'المتابعون'),
          _systemTabLabel(),
        ],
      ),
      withAppbar: true,
      withNavBar: true,
      body: FadeInUp(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 2.h),
          child: TabBarView(controller: _tabController, children: const [
            AllNotificationsTab(),
            PoetRequestTab(),
            InviteNotificationsTab(),
            FollowersNotifcationsTab(),
            SystemNotificationsTab(),
          ]),
        ),
      ),
    );
  }

  /// "النظام" with its unread count (44a: `system` from unread-count).
  Widget _systemTabLabel() {
    return BlocBuilder<NotificationsCubit, NotificationsState>(
      buildWhen: (a, b) => a.unread.system != b.unread.system,
      builder: (context, state) {
        final count = state.unread.system;
        return Tab(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Flexible(
                  child: Text('النظام', overflow: TextOverflow.ellipsis)),
              if (count > 0) ...[
                const SizedBox(width: 4),
                Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1.3),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
