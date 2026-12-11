import 'dart:convert';

import 'package:tarouq/app/features/subscription/model/subscription_plans.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/database/models/user_model.dart';

class SubscriptionRepo {
  Future<List<SubscriptionPlansModel>> fetchPlans() async {
    var res = await ApiClient()
        .defaultRequest(Endpoints.plans, {}, method: HttpMethod.get);
    return subscriptionPlansModelFromJson(json.encode(res));
  }

  // Future<String> getPaymentIntent(int planId) async {
  //   var res = await ApiClient().defaultRequest(Endpoints.getIntent(planId), {},
  //       method: HttpMethod.get);
  //   return res["data"]['client_secret'];
  // }

  // Future<UserSubscription> subscribe(
  //     {required int planId, String? paymentIntentId}) async {
  //   var res = await ApiClient().defaultRequest(Endpoints.subscribe,
  //       {'subscription_id': planId},
  //       method: HttpMethod.post);
  //   return UserSubscription.fromJson(res["data"]);
  // }

  Future<SubscriptionInitResult> initSubscription(int planId) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.subscriptionInit, {'subscription_id': planId},
        method: HttpMethod.post);
    final data = res["data"] ?? {};
    final methods = (data["PaymentMethods"] as List<dynamic>? ?? [])
        .map((e) => PaymentMethodModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final userSubscriptionId = data["user_subscription_id"] as int;
    return SubscriptionInitResult(
        paymentMethods: methods, userSubscriptionId: userSubscriptionId);
  }

  Future<UserSubscription> initFreeTrial(int planId) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.subscriptionInit, {'subscription_id': planId},
        method: HttpMethod.post);
    return UserSubscription.fromJson(res["data"]);
  }

  Future<String> executeSubscriptionPayment(
      {required int paymentMethodId,
      required int userSubscriptionId}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.subscriptionExecute,
        {
          'payment_id': paymentMethodId,
          'user_subscription_id': userSubscriptionId
        },
        method: HttpMethod.post);
    return res["data"]["paymentUrl"] as String;
  }

  Future<UserSubscription> checkSubscription() async {
    var res = await ApiClient().defaultRequest(
        Endpoints.subscriptionCheck, {}, method: HttpMethod.get);
    return UserSubscription.fromJson(res["data"]);
  }

  Future<void> cancelSubscription() async {
    await ApiClient().defaultRequest(Endpoints.subscriptionCancel, {},
        method: HttpMethod.post);
  }
}
