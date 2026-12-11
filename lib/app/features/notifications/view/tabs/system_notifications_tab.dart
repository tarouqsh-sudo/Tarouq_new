import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/cubit/system_notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/models/app_notification_model.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/notifications/notification_router.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/date_util.dart';

/// 44a: the notifications an admin sends from the dashboard (broadcasts),
/// newest first, each one in full. Opening one marks it read (and opens its
/// link, if the admin gave one); "تعليم الكل كمقروء" marks them all.
class SystemNotificationsTab extends StatefulWidget {
  const SystemNotificationsTab({super.key});

  @override
  State<SystemNotificationsTab> createState() => _SystemNotificationsTabState();
}

class _SystemNotificationsTabState extends State<SystemNotificationsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    context.read<SystemNotificationsCubit>().fetch(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocBuilder<SystemNotificationsCubit, SystemNotificationsState>(
      builder: (context, state) {
        final list = PaginatedList<AppNotification>(
          state: state,
          onFetch: ({bool refresh = false}) =>
              context.read<SystemNotificationsCubit>().fetch(refresh: refresh),
          listType: PaginatedListType.vertical,
          withRefresh: true,
          physics: const AlwaysScrollableScrollPhysics(),
          emptyWidget: Center(
            child: Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Texts.small('لا توجد إشعارات من النظام'),
            ),
          ),
          itemBuilder: (context, item, index) =>
              _SystemRow(item: item, highlighted: item.id == state.highlightId),
        );
        return Column(
          children: [
            BlocBuilder<NotificationsCubit, NotificationsState>(
              buildWhen: (a, b) => a.unread.system != b.unread.system,
              builder: (context, counts) {
                final unread = counts.unread.system > 0 ||
                    state.items.any((n) => !n.isRead);
                if (!unread) return const SizedBox.shrink();
                return Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () =>
                        context.read<SystemNotificationsCubit>().markAllRead(),
                    style: TextButton.styleFrom(
                        foregroundColor: primaryColor,
                        visualDensity: VisualDensity.compact),
                    icon: const Icon(Icons.done_all_rounded, size: 18),
                    label: Text('تعليم الكل كمقروء',
                        style: Ts.bodySmall.copyWith(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: primaryColor)),
                  ),
                );
              },
            ),
            Expanded(child: list),
          ],
        );
      },
    );
  }
}

/// One broadcast: its title and its whole text (up to 500 characters).
class _SystemRow extends StatelessWidget {
  final AppNotification item;

  /// Just opened from its push: framed for a few seconds (44a).
  final bool highlighted;

  const _SystemRow({required this.item, this.highlighted = false});

  /// Marks it read, then opens the admin's link (`data.deeplink`), if any:
  /// a user, a live group, or (48a) a web page in the browser.
  void _open(BuildContext context) {
    if (NotificationRouter.hasLink(item.data['deeplink'])) {
      // Marks it read too.
      NotificationRouter.open(NotificationType.broadcast, item.data,
          notificationId: item.id);
    } else if (!item.isRead) {
      context.read<SystemNotificationsCubit>().markRead(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _open(context),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
        decoration: BoxDecoration(
          color: highlighted
              ? primaryColor.withOpacity(.16)
              : item.isRead
                  ? Colors.transparent
                  : primaryColor.withOpacity(.08),
          borderRadius: BorderRadius.circular(10),
          border: highlighted
              ? Border.all(color: primaryColor, width: 1.5)
              : Border.all(color: Colors.transparent, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: primaryColor.withOpacity(.12),
              child: const Icon(Icons.campaign_outlined,
                  color: primaryColor, size: 20),
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.title.isNotEmpty)
                    Texts.small(item.title,
                        style: Ts.bodySmall.copyWith(
                            fontWeight: FontWeight.bold, letterSpacing: 0)),
                  if (item.description.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 0.3.h),
                      child: Texts.xSmall(item.description, maxLines: 30),
                    ),
                  if (item.createdAt != null)
                    Padding(
                      padding: EdgeInsets.only(top: 0.4.h),
                      child: Texts.xSmall(getTimeAgo(item.createdAt!),
                          color: Colors.grey.shade600,
                          fontFamily: AppConstants.appfontFamily2),
                    ),
                ],
              ),
            ),
            if (!item.isRead)
              Padding(
                padding: EdgeInsets.only(top: 0.6.h, right: 2.w),
                child:
                    const CircleAvatar(radius: 4, backgroundColor: Colors.red),
              ),
            // 48a: a row with a link can be tapped: the browser for a web
            // page, a screen in the app for a user or a group.
            if (NotificationRouter.hasLink(item.data['deeplink']))
              Padding(
                padding: EdgeInsetsDirectional.only(start: 2.w, top: 0.4.h),
                child: Icon(
                    NotificationRouter.webLink(item.data['deeplink']) != null
                        ? Icons.open_in_new_rounded
                        // Mirrored in RTL: points left, like the app's
                        // other "go" arrows.
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: primaryColor.withOpacity(0.7)),
              ),
          ],
        ),
      ),
    );
  }
}
