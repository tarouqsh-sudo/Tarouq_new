import 'package:tarouq/app/features/notifications/view/tabs/invite_notification_tab/model/invite_notifications_model.dart';
import 'package:tarouq/app/features/notifications/view/tabs/poet_request_tab/model/poet_request_model.dart';
import 'package:tarouq/app/features/notifications/models/app_notification_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/utils/app_enums.dart';

class NotificationsRepo {
  Future<InvitesListData> fetchInvitesNotifcations({required int? page}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.invitesNotifcations(page: page), {},
        method: HttpMethod.get);
    return InvitesListModel.fromJson(res).data;
  }

  /// One page of the notifications, of every type or of [type] only.
  Future<AppNotificationPage> fetchNotifications(
      {required int? page, String? type}) async {
    final res = await ApiClient().defaultRequest(
        Endpoints.notifications(page: page, type: type), null,
        method: HttpMethod.get);
    return AppNotificationPage.fromJson(res['data']);
  }

  Future<UnreadCounts> fetchUnreadCount() async {
    final res = await ApiClient().defaultRequest(
        Endpoints.notificationsUnreadCount, null,
        method: HttpMethod.get);
    return UnreadCounts.fromJson(Map<String, dynamic>.from(res['data'] ?? res));
  }

  /// Marks [ids] read; or every notification of [type] (44a: `broadcast`
  /// for the System tab); or every notification when both are null. With
  /// both, only those ids that are of that type.
  Future<UnreadCounts> markRead({List<int>? ids, String? type}) async {
    final res = await ApiClient().defaultRequest(
        Endpoints.notificationsRead,
        ids == null && type == null
            ? null
            : {if (ids != null) 'ids': ids, if (type != null) 'type': type});
    return UnreadCounts.fromJson(Map<String, dynamic>.from(res['data'] ?? res));
  }

  Future<void> acceptOrRejectInviteRequest(
      int groupId, bool isAccept, InvitedUserRole role,
      {int? userId}) async {
    await ApiClient().defaultRequest(Endpoints.acceptOrRejectInviteRequest, {
      'group_id': groupId,
      'role': role.name,
      'status': isAccept ? "accepted" : "rejected",
      "user_id": userId
    });
  }

  // Add these methods to your existing NotificationsRepo class

  Future<PoetRequestListData> fetchPoetRequests({int page = 1}) async {
    final response = await ApiClient().defaultRequest(
        Endpoints.poetsRequests(page: page), {},
        method: HttpMethod.get);
    return PoetRequestListModel.fromJson(response).data;
  }

  // Future<void> acceptOrRejectPoetRequest(
  //     int requestId, bool accept, InvitedUserRole role) async {
  //   await ApiClient().defaultRequest(
  //     '/notifications/poet-requests/$requestId/${accept ? 'accept' : 'reject'}',
  //     data: {'role': role.name},
  //   );
  // }
}
