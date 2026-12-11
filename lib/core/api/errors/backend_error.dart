// To parse this JSON data, do
//
//     final errorModel = errorModelFromJson(jsonString);

import 'dart:convert';

BackendError errorModelFromJson(String str) =>
    BackendError.fromJson(json.decode(str));

class BackendError {
  final String? message;
  final String? success;
  final int? statusCode;
  final List<String>? errorsList;
  final String? errorsString;

  BackendError(
      {this.message,
      this.success,
      this.statusCode,
      this.errorsList,
      this.errorsString});

  factory BackendError.fromJson(Map<String, dynamic> json) => BackendError(
        message: json["message"]?.toString(),
        // Laravel sends "false", Node sends false.
        success: json["success"]?.toString(),
        statusCode: int.tryParse(
            (json["status_code"] ?? json["status_ code"])?.toString() ?? ''),
        errorsList: _errors(json["errors"]),
        errorsString: _errors(json["errors"])?.join('\n'),
      );

  /// `errors` is a list of strings on both servers; anything else (a map of
  /// field errors, null) is flattened to strings.
  static List<String>? _errors(dynamic raw) {
    if (raw == null) return null;
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is Map) {
      return raw.values
          .expand((v) => v is List ? v : [v])
          .map((e) => e.toString())
          .toList();
    }
    return [raw.toString()];
  }
}
