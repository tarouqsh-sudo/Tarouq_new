import 'package:tarouq/app/features/chats/models/chat_model.dart';

class ConfigRouteModel {
  final String title;
  final bool isTermsOfUse;
  final bool isPrivacyPolicy;
  final bool isAboutUs;

  ConfigRouteModel({
    required this.title,
    this.isTermsOfUse = false,
    this.isPrivacyPolicy = false,
    this.isAboutUs = false,
  });
}

class VerificationRouteModel {
  final String phone;
  final String phoneCode;
  final bool fromForgetPassword;
  final bool autoSendCode;

  VerificationRouteModel({
    required this.phone,
    required this.phoneCode,
    required this.fromForgetPassword,
    this.autoSendCode = false,
  });
}

class ChangePasswordRouteModel {
  final String tempToken;

  ChangePasswordRouteModel({
    required this.tempToken,
  });
}

class FollowAndFollowingRouteModel {
  final int tabIndex;
  final int? uid;

  FollowAndFollowingRouteModel({required this.tabIndex, this.uid});
}

class ConversationRouteModel {
  final String? receiverId;
  final String? receiverName;
  final String? receiverImage;
  final Chat? existingChat;

  ConversationRouteModel({
    this.receiverId,
    this.receiverName,
    this.receiverImage,
    this.existingChat,
  });
}
