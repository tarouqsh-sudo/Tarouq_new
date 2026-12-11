// To parse this JSON data, do
//
//     final paymentPlansModel = paymentPlansModelFromJson(jsonString);

import 'dart:convert';

import 'package:tarouq/core/database/models/user_model.dart';

List<SubscriptionPlansModel> subscriptionPlansModelFromJson(String str) =>
    List<SubscriptionPlansModel>.from(
        json.decode(str).map((x) => SubscriptionPlansModel.fromJson(x)));

class SubscriptionPlansModel {
  final int? id;
  final String? name;
  final dynamic description;
  final int? isPaid;
  final double? cost;
  final String? stripePriceId;
  final dynamic costAfterDiscount;
  final dynamic discountEndDate;
  final String? durationType;
  final int? billingCycleDays;
  final int? isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool? available;
  final List<UserSubscription>? userSubscription;

  SubscriptionPlansModel({
    this.id,
    this.name,
    this.description,
    this.isPaid,
    this.cost,
    this.stripePriceId,
    this.costAfterDiscount,
    this.discountEndDate,
    this.durationType,
    this.billingCycleDays,
    this.isActive,
    this.createdAt,
    this.updatedAt,
    this.available,
    this.userSubscription,
  });

  factory SubscriptionPlansModel.fromJson(Map<String, dynamic> json) =>
      SubscriptionPlansModel(
        id: json["id"],
        name: json["name"],
        description: json["description"],
        isPaid: json["is_paid"],
        cost: double.parse(json["cost"].toString()) ,
        stripePriceId: json["stripe_price_id"],
        costAfterDiscount: json["cost_after_discount"],
        discountEndDate: json["discount_end_date"],
        durationType: json["duration_type"],
        billingCycleDays: json["billing_cycle_days"],
        isActive: json["is_active"],
        createdAt: json["created_at"] == null
            ? null
            : DateTime.parse(json["created_at"]),
        updatedAt: json["updated_at"] == null
            ? null
            : DateTime.parse(json["updated_at"]),
        available: json["available"],
        userSubscription: json["user_subscription"] == null
            ? []
            : List<UserSubscription>.from(json["user_subscription"]!
                .map((x) => UserSubscription.fromJson(x))),
      );
}

class PaymentMethodModel {
  final int paymentMethodId;
  final String paymentMethodAr;
  final String paymentMethodEn;
  final String paymentMethodCode;
  final bool isDirectPayment;
  final num serviceCharge;
  final num totalAmount;
  final String currencyIso;
  final String imageUrl;
  final bool isEmbeddedSupported;
  final String paymentCurrencyIso;

  PaymentMethodModel({
    required this.paymentMethodId,
    required this.paymentMethodAr,
    required this.paymentMethodEn,
    required this.paymentMethodCode,
    required this.isDirectPayment,
    required this.serviceCharge,
    required this.totalAmount,
    required this.currencyIso,
    required this.imageUrl,
    required this.isEmbeddedSupported,
    required this.paymentCurrencyIso,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) =>
      PaymentMethodModel(
        paymentMethodId: json["PaymentMethodId"],
        paymentMethodAr: json["PaymentMethodAr"] ?? "",
        paymentMethodEn: json["PaymentMethodEn"] ?? "",
        paymentMethodCode: json["PaymentMethodCode"] ?? "",
        isDirectPayment: json["IsDirectPayment"] ?? false,
        serviceCharge: json["ServiceCharge"] ?? 0,
        totalAmount: json["TotalAmount"] ?? 0,
        currencyIso: json["CurrencyIso"] ?? "",
        imageUrl: json["ImageUrl"] ?? "",
        isEmbeddedSupported: json["IsEmbeddedSupported"] ?? false,
        paymentCurrencyIso: json["PaymentCurrencyIso"] ?? "",
      );
}

class SubscriptionInitResult {
  final List<PaymentMethodModel> paymentMethods;
  final int userSubscriptionId;

  SubscriptionInitResult({
    required this.paymentMethods,
    required this.userSubscriptionId,
  });
}
