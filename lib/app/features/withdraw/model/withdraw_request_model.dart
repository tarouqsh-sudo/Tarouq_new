import 'package:tarouq/core/utils/date_util.dart';

/// One of my withdrawal requests from `POST /withdraw/withdraws`.
class WithdrawRequestModel {
  final int id;
  final int? diamonds;
  final String? amount;
  final String status;
  final String? methodName;
  final DateTime? createdAt;

  const WithdrawRequestModel({
    required this.id,
    this.diamonds,
    this.amount,
    required this.status,
    this.methodName,
    this.createdAt,
  });

  factory WithdrawRequestModel.fromJson(Map<String, dynamic> json) {
    final method = json['withdrawal_method'] ?? json['method'];
    return WithdrawRequestModel(
      id: json['id'],
      diamonds: int.tryParse(json['diamonds']?.toString() ?? ''),
      amount: json['amount']?.toString(),
      status: json['status']?.toString() ?? '',
      methodName: method is Map
          ? method['method_name']?.toString()
          : json['method_name']?.toString(),
      createdAt: parseServerUtc(json['created_at']?.toString()),
    );
  }

  /// `data` is either the list or a page holding it.
  static List<WithdrawRequestModel> listFrom(dynamic data) {
    final raw = data is Map ? data['data'] : data;
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => WithdrawRequestModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
