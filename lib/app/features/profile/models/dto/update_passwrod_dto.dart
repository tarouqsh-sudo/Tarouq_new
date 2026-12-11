import 'dart:convert';

String updatePasswordDtoToJson(UpdatePasswordDto data) =>
    json.encode(data.toJson());

class UpdatePasswordDto {
  final String newPassword;
  final String oldPassword;

  UpdatePasswordDto({
    required this.newPassword,
    required this.oldPassword,
  });

  Map<String, dynamic> toJson() => {
        "new_password": newPassword,
        "old_password": oldPassword,
        "new_password_confirmation": newPassword
      };
}
