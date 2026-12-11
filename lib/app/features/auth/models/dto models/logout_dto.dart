import 'dart:convert';

String logoutDtoToJson(LogoutDto data) => json.encode(data.toJson());

class LogoutDto {
  String? fcmToken;

  LogoutDto({
    this.fcmToken,
  });

  Map<String, dynamic> toJson() => {
        "fcm_token": fcmToken,
      };
}
