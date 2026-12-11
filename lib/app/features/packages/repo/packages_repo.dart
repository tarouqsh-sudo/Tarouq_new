import 'package:tarouq/app/features/packages/model/package_model.dart';
import 'package:tarouq/app/features/subscription/model/subscription_plans.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';

class PackagesRepo {
  Future<PackagesListData> fetchPackages({required int? page}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.packages(page: page), {},
        method: HttpMethod.get);
    return PackagesModel.fromJson(res).data;
  }

  Future<SubscriptionInitResult> initPackagePayment(int packageId) async {
    final res = await ApiClient().defaultRequest(
        Endpoints.getPackagePaymentIntent(packageId), {},
        method: HttpMethod.get);
    final methods = (res["data"] as List<dynamic>? ?? [])
        .map(
          (e) => PaymentMethodModel.fromJson(
            e as Map<String, dynamic>,
          ),
        )
        .toList();

    return SubscriptionInitResult(
      paymentMethods: methods,
      userSubscriptionId: packageId,
    );
  }

  Future<String> executePackagePayment({
    required int packageId,
    required int paymentMethodId,
  }) async {
    final res = await ApiClient().defaultRequest(
      Endpoints.buyPackage,
      {
        "package_id": packageId,
        "payment_id": paymentMethodId,
      },
      method: HttpMethod.post,
    );
    final data = res["data"] ?? {};
    return data["payment_url"] as String;
  }

  Future<void> verifyIosPackagePurchase({
    required int packageId,
    required String productId,
    required String receipt,
    String? transactionId,
  }) async {
    await ApiClient().defaultRequest(
      Endpoints.verifyIosPackagePurchase,
      {
        "package_id": packageId,
        "product_id": productId,
        "receipt": receipt,
        "transaction_id": transactionId,
        "platform": "ios"
      },
      method: HttpMethod.post,
    );
  }
}
