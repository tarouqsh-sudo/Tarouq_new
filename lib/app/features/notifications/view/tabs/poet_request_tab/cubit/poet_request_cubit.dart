import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/notifications/repo/notifications_repo.dart';
import 'package:tarouq/app/features/notifications/view/tabs/poet_request_tab/model/poet_request_model.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

part 'poet_request_state.dart';

class PoetRequestCubit extends Cubit<PoetRequestState> {
  late final PaginationHelper<PoetRequestModel> _paginationHelper;
  final NotificationsRepo repo;

  PoetRequestCubit(this.repo) : super(const PoetRequestState()) {
    _paginationHelper = PaginationHelper<PoetRequestModel>(
      (int page, _) async => await repo.fetchPoetRequests(page: page),
    );
  }
  Future<void> fetchPoetRequests({bool refresh = false}) async {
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

  Future<void> handleRespondToRequest(
      int groupId, bool accept, InvitedUserRole role, int userId) async {
    // One group can have requests from several poets: match the poet too.
    final requestIndex = state.items.indexWhere((request) =>
        request.groupId == groupId &&
        (request.user?.id ?? request.userId) == userId);
    if (requestIndex < 0) return;
    // A refused answer (e.g. 400 "switch to poet first") leaves the request
    // waiting on the server, so the row goes back to what it was.
    final originalStatus = state.items[requestIndex].status;
    try {
      emit(state.copyWith(requestRespondStatus: Status.loading));

      final updatedItems = List<PoetRequestModel>.from(state.items);
      updatedItems[requestIndex].status =
          accept ? FollowStatus.accepted : FollowStatus.rejected;

      emit(state.copyWith(
          items: updatedItems, requestRespondStatus: Status.loaded));

      if (accept) {
        await repo.acceptOrRejectInviteRequest(groupId, true, role,
            userId: userId);
      } else {
        await repo.acceptOrRejectInviteRequest(groupId, false, role,
            userId: userId);
      }
    } catch (e) {
      final updatedItems = List<PoetRequestModel>.from(state.items);
      updatedItems[requestIndex].status = originalStatus;
      emit(state.copyWith(
          items: updatedItems,
          error: e is CustomDioException ? e : null,
          requestRespondStatus: Status.failed));
    }
  }
}
