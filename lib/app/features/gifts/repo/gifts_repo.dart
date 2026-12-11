import 'package:tarouq/app/features/gifts/model/user_gifts_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';

class GiftsRepo {
  Future<UserGiftModelData> fetchReceivedGifts({required int? page}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.receivedGifts(page: page), {},
        method: HttpMethod.get);
    return UserGiftsModel.fromJson(res).data;
  }

  Future<void> sendGift({
    required int userId,
    required int giftId,
    required int? diamond,
    required int groupId,
  }) async {
    // 46a: the duel the gift is sent in; the server tells the room.
    await ApiClient().defaultRequest(
      Endpoints.sendGift,
      {
        "to_user_id": userId,
        'gift_id': giftId,
        'diamond': diamond,
        "group_id": groupId
      },
    );
  }
}
