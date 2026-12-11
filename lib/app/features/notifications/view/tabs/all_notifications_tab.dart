import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';
import 'package:tarouq/app/features/notifications/models/app_notification_model.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/notifications/notification_router.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_image.dart';
import 'package:tarouq/core/utils/date_util.dart';

/// Every notification from `GET /notifications`, newest first. The rows it
/// shows are marked read on the server, except system notifications (44a),
/// which their own tab marks.
class AllNotificationsTab extends StatefulWidget {
  const AllNotificationsTab({super.key});

  @override
  State<AllNotificationsTab> createState() => _AllNotificationsTabState();
}

class _AllNotificationsTabState extends State<AllNotificationsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NotificationsCubit>();
    cubit.fetch(refresh: true).then((_) => cubit.markShownRead());
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocBuilder<NotificationsCubit, NotificationsState>(
      builder: (context, state) {
        return PaginatedList<AppNotification>(
          state: state,
          onFetch: ({bool refresh = false}) {
            final cubit = context.read<NotificationsCubit>();
            return cubit
                .fetch(refresh: refresh)
                .then((_) => cubit.markShownRead());
          },
          listType: PaginatedListType.vertical,
          withRefresh: true,
          physics: const AlwaysScrollableScrollPhysics(),
          emptyWidget: Center(
            child: Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Texts.small('لا توجد إشعارات'),
            ),
          ),
          itemBuilder: (context, item, index) => _NotificationRow(item: item),
        );
      },
    );
  }
}

class _NotificationRow extends StatelessWidget {
  final AppNotification item;

  const _NotificationRow({required this.item});

  IconData get _icon {
    switch (item.type) {
      case NotificationType.like:
        return Icons.favorite_border;
      case NotificationType.comment:
        return Icons.mode_comment_outlined;
      case NotificationType.requestFollow:
        return Icons.person_add_alt;
      case NotificationType.joinRequest:
      case NotificationType.groupMembers:
        return Icons.group_outlined;
      case NotificationType.invitation:
        return Icons.mail_outline;
      case NotificationType.sendGift:
        return Icons.card_giftcard;
      case NotificationType.audienceVote:
        return Icons.how_to_vote_outlined;
      case NotificationType.poolStarted:
        return Icons.mic_none;
      case NotificationType.broadcast:
        return Icons.campaign_outlined;
      default:
        return Icons.notifications_none;
    }
  }

  /// 39a: the sender's current picture (`sender_image`, missing when they
  /// have none).
  String? get _senderImage {
    final image = item.data['sender_image'] ??
        NotificationRouter.notificationDataOf(item.data)['sender_image'];
    final url = image?.toString();
    return url == null || url.isEmpty ? null : url;
  }

  /// The sender's picture with the type as a small badge, or only the
  /// type when there is no picture.
  Widget _leading() {
    final typeIcon = CircleAvatar(
      radius: 18,
      backgroundColor: primaryColor.withOpacity(.12),
      child: Icon(_icon, color: primaryColor, size: 20),
    );
    final image = _senderImage;
    if (image == null) return typeIcon;
    return SizedBox.square(
      dimension: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AppCachedImage(url: image, isCircular: true, radius: 20),
          PositionedDirectional(
            bottom: -2,
            end: -2,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: primaryColor.withOpacity(.25)),
              ),
              child: Icon(_icon, color: primaryColor, size: 11),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      // 44a: a system notification is marked read, then opens its link or
      // the System tab with it highlighted.
      onTap: () => NotificationRouter.open(item.type, item.data,
          notificationId: item.id),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
        decoration: BoxDecoration(
          color: item.isRead ? Colors.transparent : primaryColor.withOpacity(.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _leading(),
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
                    Texts.xSmall(item.description, maxLines: 3),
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
                child: const CircleAvatar(radius: 4, backgroundColor: Colors.red),
              ),
          ],
        ),
      ),
    );
  }
}
