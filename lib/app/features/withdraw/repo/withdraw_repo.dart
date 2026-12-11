import 'package:tarouq/app/features/withdraw/model/request_withdraw_dto.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_model.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_request_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';

class WithdrawRepo {
  Future<WithdrawModel> getWithdrawMethods() async {
    var res = await ApiClient().defaultRequest(Endpoints.withdrawalMethods, {},
        method: HttpMethod.get);
    return WithdrawModel.fromJson(res);
  }

  Future<void> requestWithdraw(RequestWithdrawDto dto) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.requestWithdrawal, dto.toJson(),
        method: HttpMethod.post);
  }

  Future<List<WithdrawRequestModel>> getMyWithdrawals() async {
    final res = await ApiClient().defaultRequest(Endpoints.myWithdrawals, null);
    return WithdrawRequestModel.listFrom(res['data']);
  }
}
