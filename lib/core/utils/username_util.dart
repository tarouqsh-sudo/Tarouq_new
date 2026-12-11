import 'package:flutter/services.dart';

/// The server's username rules: 3 to 20 characters, only `a-z`, `0-9`, `_`
/// and `.`, no `_` or `.` at either end, and no `..`. Input is lowercased.
abstract class UsernameUtil {
  UsernameUtil._();

  static const int minLength = 3;
  static const int maxLength = 20;

  static final RegExp _pattern = RegExp(r'^[a-z0-9](?:[a-z0-9_.]*[a-z0-9])?$');

  /// The server's original wording (API changes doc, 2026-11-05), which
  /// the app keeps even if the server's message changes.
  static const String formatMessage =
      'اسم المستخدم يقبل فقط a-z و 0-9 و _ و . (من 3 إلى 20 حرفاً، ولا يبدأ أو ينتهي بـ _ أو .)';

  static const String takenMessage = 'اسم المستخدم مستخدم مسبقاً';

  static bool isValid(String value) =>
      value.length >= minLength &&
      value.length <= maxLength &&
      _pattern.hasMatch(value) &&
      !value.contains('..');

  /// Lowercases what's typed and drops characters the server refuses.
  static final List<TextInputFormatter> inputFormatters = [
    TextInputFormatter.withFunction((oldValue, newValue) {
      final text = newValue.text.toLowerCase();
      return newValue.copyWith(text: text);
    }),
    FilteringTextInputFormatter.allow(RegExp(r'[a-z0-9_.]')),
    LengthLimitingTextInputFormatter(maxLength),
  ];
}
