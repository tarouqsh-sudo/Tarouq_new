import 'dart:convert';

import 'package:tarouq/app/features/withdraw/model/withdraw_model.dart';

class RequestWithdrawDto {
  final int? diamonds;
  final int? withdrawalMethodId;
  final List<MethodField>? methodFields;

  RequestWithdrawDto(
    this.diamonds,
    this.withdrawalMethodId,
    this.methodFields,
  );

  Map<String, dynamic> toJson() {
    final methodFieldsList =
        methodFields?.map((field) => {'${field.inputName}': '${field.inputValue}'}).toList();
    return {
      "diamonds": diamonds,
      "withdrawal_method_id": withdrawalMethodId,
      "method_fields":
          base64Url.encode(utf8.encode(jsonEncode(methodFieldsList)))
    };
  }
}
