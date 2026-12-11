import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/notifications/repo/notifications_repo.dart';
import 'package:tarouq/app/features/notifications/view/tabs/invite_notification_tab/model/invite_notifications_model.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

part 'invite_notification_state.dart';

class InviteNotificationCubit extends Cubit<InviteNotificationState> {
  late final PaginationHelper<InviteModel> _paginationHelper;
  final NotificationsRepo repo;

  InviteNotificationCubit(this.repo) : super(const InviteNotificationState()) {
    _paginationHelper = PaginationHelper<InviteModel>(
      (int page, _) async => await repo.fetchInvitesNotifcations(page: page),
    );
  }
  Future<void> fetchInvitesNotifications({bool refresh = false}) async {
    emit(state.copyWith(
        status: Status.loading, items: refresh ? [] : state.items));

    try {
      final result = await _paginationHelper.fetchData(refresh: refresh);
      emit(state.copyWith(
        status: Status.loaded,
        items: result.data,
        hasReachedMax: result.hasReachedMax,
      ));
    } on CustomDioException catch (e) {
      emit(state.copyWith(status: Status.failed, error: e));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(status: Status.failed));
    }
  }

  Future<void> handleRespondToInvite(int groupId, bool accept,InvitedUserRole role) async {
    final inviteIndex =
        state.items.indexWhere((invite) => invite.groupId == groupId);
    print(inviteIndex);
    try {
      emit(state.copyWith(inviteRespondStatus: Status.loading));

      final updatedItems = List<InviteModel>.from(state.items);
      updatedItems[inviteIndex].status =
          accept ? FollowStatus.accepted : FollowStatus.rejected;

      emit(state.copyWith(
          items: updatedItems, inviteRespondStatus: Status.loaded));

      if (accept) {
        await repo.acceptOrRejectInviteRequest(groupId, true,role);
      } else {
        await repo.acceptOrRejectInviteRequest(groupId, false,role);
      }
    } catch (e) {
      final updatedItems = List<InviteModel>.from(state.items);
      updatedItems[inviteIndex].status = FollowStatus.pending;
      emit(state.copyWith(
          items: updatedItems,
          error: e is CustomDioException ? e : null,
          inviteRespondStatus: Status.failed));
    }
  }
}
