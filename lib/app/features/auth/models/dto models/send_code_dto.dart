import 'dart:convert';

String sendCodeDtoToJson(SendCodeDto data) =>
    json.encode(data.toJson());

class SendCodeDto {
  final String phone;
  final String phoneCode;

  SendCodeDto({
    required this.phone,
    required this.phoneCode,
  });

  Map<String, dynamic> toJson() => {
        "phone": phone,
        "phone_code": phoneCode,
      };
}
