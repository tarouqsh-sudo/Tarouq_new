import 'package:tarouq/core/database/models/user_model.dart';
import 'package:tarouq/core/utils/app_enums.dart';
import 'package:tarouq/core/utils/date_util.dart';

/// Body of `POST /profile/switch-role`. The poet fields are optional, but
/// at least one specialization is required the first time someone becomes
/// a poet.
class SwitchRoleDto {
  final AccountRole role;
  List<int>? poetSpecializationId;
  String? literaryTitle;
  String? biography;
  String? address;
  DateTime? birthDate;

  SwitchRoleDto(this.role);

  Map<String, dynamic> toJson() => {
        'role': role.name,
        if (role == AccountRole.poet) ...{
          if (poetSpecializationId?.isNotEmpty ?? false)
            'poet_specialization_id': poetSpecializationId,
          if (literaryTitle != null) 'literary_title': literaryTitle,
          if (biography != null) 'biography': biography,
          if (address != null) 'address': address,
          if (birthDate != null) 'birth_date': convertSimpleFormat(birthDate!),
        },
      };
}

/// The user in `data`, plus three flags next to `data`.
class SwitchRoleResult {
  final UserModel user;

  /// Open the subscription screen.
  final bool requiresSubscription;

  /// The free trial started (once ever).
  final bool trialGranted;

  /// Back to user with a paid plan that keeps billing.
  final bool subscriptionActive;

  const SwitchRoleResult({
    required this.user,
    required this.requiresSubscription,
    required this.trialGranted,
    required this.subscriptionActive,
  });

  factory SwitchRoleResult.fromJson(Map<String, dynamic> json) =>
      SwitchRoleResult(
        user: UserModel.fromJson(json['data']),
        requiresSubscription: _flag(json['requires_subscription']),
        trialGranted: _flag(json['trial_granted']),
        subscriptionActive: _flag(json['subscription_active']),
      );

  static bool _flag(dynamic v) => v == true || v == 1 || v == 'true';
}
