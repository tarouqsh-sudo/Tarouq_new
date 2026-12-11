import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/gifts/model/user_gifts_model.dart';
import 'package:tarouq/app/features/gifts/repo/gifts_repo.dart';
import 'package:tarouq/app/global/widgets/custom_circle_image.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';
part 'gifts_state.dart';

class GiftsCubit extends Cubit<GiftsState> {
  final GiftsRepo _repo;
  late final PaginationHelper<RecievedGiftInfo> _paginationHelper;

  GiftsCubit(this._repo) : super(const GiftsState()) {
    _paginationHelper = PaginationHelper<RecievedGiftInfo>(
      (page, _) async => await _repo.fetchReceivedGifts(page: page),
    );
  }

  Future<void> fetchReceivedGifts({bool refresh = false}) async {
    emit(state.copyWith(
        status: Status.loading,
        items: refresh == true ? [] : state.items,
        error: null,
        sendGiftStatus: Status.initial));
    try {
      final result = await _paginationHelper.fetchData(refresh: refresh);
      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          status: Status.failed, error: e is CustomDioException ? e : null));
    }
  }

//TODO: create dto
  Future<void> sendGift(
      {required int userId,
      required int giftId,
      required int groupId,
      required int diamond}) async {
    try {
      emit(state.copyWith(sendGiftStatus: Status.loading));
      await _repo.sendGift(
          userId: userId, giftId: giftId, diamond: diamond, groupId: groupId);
      emit(state.copyWith(sendGiftStatus: Status.loaded));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          sendGiftStatus: Status.failed,
          error: e is CustomDioException ? e : null));
    }
  }
}
