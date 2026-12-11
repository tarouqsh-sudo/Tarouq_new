import 'dart:convert';

String changePasswordDtoToJson(ChangePasswordDto data) =>
    json.encode(data.toJson());

class ChangePasswordDto {
  final String password;
  final String confirmPassword;
  final String customToken;

  ChangePasswordDto({
    required this.customToken,
    required this.password,
    required this.confirmPassword,
  });

  Map<String, dynamic> toJson() => {
        "password": password,
        "password_confirmation": confirmPassword,
      };
}
