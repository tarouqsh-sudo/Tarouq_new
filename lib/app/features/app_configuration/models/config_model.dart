// To parse this JSON data, do
//
//     final configModel = configModelFromJson(jsonString);

import 'package:meta/meta.dart';
import 'dart:convert';

import 'package:tarouq/core/database/models/user_model.dart';

ConfigModel configModelFromJson(String str) =>
    ConfigModel.fromJson(json.decode(str));

class ConfigModel {
  final String? termsOfUse;
  final String? privacyPolicy;
  final String? aboutUs;
  final String? contactUsEmail;
  final String? contactUsPhone;
  final String? contactUsWhatsappNumber;
  final String? contactUsWebsite;
  final String? contactUsFacebook;
  final String? contactUsInstagram;
  final String? contactUsTiktok;
  final String? contactUsSnapchat;
  final int? userDiamonds;
  final DiamondPrice? minimumWithdrawal;
  final DiamondPrice? maximumWithdrawal;
  final DiamondPrice? profitPercentageAdmin;
  final DiamondPrice? profitPercentagePoet;
  final DiamondPrice? profitPercentageAdminGroup;
  final DiamondPrice? diamondPrice;
  final List<Specialization>? poetSpecializations;

  ConfigModel({
    this.userDiamonds,
    this.termsOfUse,
    this.privacyPolicy,
    this.aboutUs,
    this.contactUsEmail,
    this.contactUsPhone,
    this.contactUsWhatsappNumber,
    this.contactUsWebsite,
    this.contactUsFacebook,
    this.contactUsInstagram,
    this.contactUsTiktok,
    this.contactUsSnapchat,
    this.minimumWithdrawal,
    this.maximumWithdrawal,
    this.profitPercentageAdmin,
    this.profitPercentagePoet,
    this.profitPercentageAdminGroup,
    this.diamondPrice,
    this.poetSpecializations,
  });

  factory ConfigModel.fromJson(Map<String, dynamic> json) => ConfigModel(
        userDiamonds: json['user_diamonds'],
        termsOfUse: json["terms_of_use"],
        privacyPolicy: json["privacy_policy"],
        aboutUs: json["about_us"],
        contactUsEmail: json["contact_us_email"],
        contactUsPhone: json["contact_us_phone"],
        contactUsWhatsappNumber: json["contact_us_whatsapp_number"],
        contactUsWebsite: json["contact_us_website"],
        contactUsFacebook: json["contact_us_facebook"],
        contactUsInstagram: json["contact_us_instagram"],
        contactUsTiktok: json["contact_us_tiktok"],
        contactUsSnapchat: json["contact_us_snapchat"],
        minimumWithdrawal: DiamondPrice.fromJson(json["minimum_withdrawal"]),
        maximumWithdrawal: DiamondPrice.fromJson(json["maximum_withdrawal"]),
        profitPercentageAdmin:
            DiamondPrice.fromJson(json["profit_percentage_admin"]),
        profitPercentagePoet:
            DiamondPrice.fromJson(json["profit_percentage_poet"]),
        profitPercentageAdminGroup:
            DiamondPrice.fromJson(json["profit_percentage_admin_group"]),
        diamondPrice: DiamondPrice.fromJson(json["diamond_price"]),
        poetSpecializations: List<Specialization>.from(
            json["poet_specializations"]
                .map((x) => Specialization.fromJson(x))),
      );
}

class DiamondPrice {
  final int id;
  final String key;
  final String value;
  final DateTime createdAt;
  final DateTime updatedAt;

  DiamondPrice({
    required this.id,
    required this.key,
    required this.value,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DiamondPrice.fromJson(Map<String, dynamic> json) => DiamondPrice(
        id: json["id"],
        key: json["key"],
        value: json["value"],
        createdAt: DateTime.parse(json["created_at"]),
        updatedAt: DateTime.parse(json["updated_at"]),
      );
}
