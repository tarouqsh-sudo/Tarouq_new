import 'dart:convert';

String checkCodeDtoToJson(CheckCodeDto data) => json.encode(data.toJson());

class CheckCodeDto {
  final String phone;
  final String phoneCode;
  final String code;

  CheckCodeDto({
    required this.phone,
    required this.phoneCode,
    required this.code,
  });

  Map<String, dynamic> toJson() => {
        "phone": phone,
        "phone_code": phoneCode,
        "code": code,
      };
}
