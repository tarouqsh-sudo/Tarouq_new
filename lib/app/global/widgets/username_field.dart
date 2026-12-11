import 'dart:async';

import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/auth/repo/auth_repo.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/username_util.dart';

enum _CheckState { idle, checking, available, taken, refused, failed }

/// Optional @username input. Checks availability as the user types (with a
/// debounce) and offers the server's suggestions when the name is taken.
///
/// [onChanged] gets the name to send, or null when the field is empty or
/// still holds [initialValue].
class UsernameField extends StatefulWidget {
  final String? initialValue;
  final ValueChanged<String?> onChanged;

  const UsernameField({super.key, this.initialValue, required this.onChanged});

  @override
  State<UsernameField> createState() => _UsernameFieldState();
}

class _UsernameFieldState extends State<UsernameField> {
  static const _debounce = Duration(milliseconds: 400);

  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue ?? '');
  final _repo = AuthRepo();
  Timer? _timer;
  int _requestId = 0;

  _CheckState _check = _CheckState.idle;
  String? _checkedName;

  /// The exact form the server will store.
  String? _normalized;
  String? _serverMessage;
  List<String> _suggestions = const [];

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  bool _isUnchanged(String value) =>
      value.isEmpty || value == (widget.initialValue ?? '');

  void _onChanged(String value) {
    _timer?.cancel();
    _requestId++;
    widget.onChanged(_isUnchanged(value) ? null : value);

    if (_isUnchanged(value) || !UsernameUtil.isValid(value)) {
      setState(() => _check = _CheckState.idle);
      return;
    }
    setState(() => _check = _CheckState.checking);
    _timer = Timer(_debounce, () => _runCheck(value));
  }

  Future<void> _runCheck(String value) async {
    final id = _requestId;
    try {
      final result = await _repo.checkUsername(value);
      if (!mounted || id != _requestId) return;
      setState(() {
        _checkedName = value;
        _check = result.available ? _CheckState.available : _CheckState.taken;
        _normalized = result.normalized.isEmpty ? value : result.normalized;
        _suggestions = result.suggestions;
      });
    } on CustomDioException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _checkedName = value;
        // 422: bad format or a reserved name, with the server's message.
        _check = e.errorType == ErrorType.unprocessableContent
            ? _CheckState.refused
            : _CheckState.failed;
        _serverMessage = e.backendError?.errorsList?.firstOrNull ??
            e.backendError?.message;
        _suggestions = const [];
      });
    }
  }

  void _useSuggestion(String name) {
    _controller.text = name;
    _controller.selection = TextSelection.collapsed(offset: name.length);
    _onChanged(name);
  }

  /// Marks the field red on submit. The reason is already in the status
  /// line under it, so the error text itself is empty.
  String? _validate(String? value) {
    final name = value ?? '';
    if (_isUnchanged(name)) return null;
    if (!UsernameUtil.isValid(name)) return '';
    if (name == _checkedName &&
        (_check == _CheckState.taken || _check == _CheckState.refused)) {
      return '';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputField(
          formContext: context,
          controller: _controller,
          keyboardType: TextInputType.text,
          autofillHints: const [AutofillHints.username],
          inputFormatters: UsernameUtil.inputFormatters,
          suffixText: '@',
          label: 'اسم المستخدم (اختياري)',
          hintText: 'مثال: ali_9',
          validator: _validate,
          onChange: _onChanged,
        ),
        _status(),
      ],
    );
  }

  Widget _status() {
    final value = _controller.text;
    if (value.isNotEmpty &&
        !_isUnchanged(value) &&
        !UsernameUtil.isValid(value)) {
      return _line(UsernameUtil.formatMessage, Colors.redAccent);
    }
    switch (_check) {
      case _CheckState.idle:
        return const SizedBox.shrink();
      case _CheckState.checking:
        return Padding(
          padding: EdgeInsets.only(top: 0.8.h),
          child: Row(children: [
            const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 1.5)),
            SizedBox(width: 2.w),
            Texts.xSmall('جارٍ التحقق...', color: Colors.grey.shade700),
          ]),
        );
      case _CheckState.available:
        return Padding(
          padding: EdgeInsets.only(top: 0.8.h),
          child: Row(children: [
            Texts.xSmall('اسم المستخدم متاح: ', color: Colors.green),
            Text('@${_normalized ?? value}',
                textDirection: TextDirection.ltr,
                style: Ts.bodySmall.copyWith(
                    color: Colors.green, fontSize: 13, letterSpacing: 0)),
          ]),
        );
      case _CheckState.refused:
        return _line(_serverMessage ?? UsernameUtil.formatMessage,
            Colors.redAccent);
      case _CheckState.failed:
        return _line('تعذر التحقق من اسم المستخدم الآن', Colors.grey.shade700);
      case _CheckState.taken:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _line(UsernameUtil.takenMessage, Colors.redAccent),
            if (_suggestions.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: 0.5.h),
                child: Wrap(
                  spacing: 2.w,
                  runSpacing: 0.5.h,
                  children: [
                    for (final s in _suggestions)
                      ActionChip(
                        label: Text('@$s',
                            textDirection: TextDirection.ltr,
                            style: Ts.bodySmall.copyWith(
                                color: primaryColor, fontSize: 13)),
                        onPressed: () => _useSuggestion(s),
                      ),
                  ],
                ),
              ),
          ],
        );
    }
  }

  Widget _line(String text, Color color) => Padding(
        padding: EdgeInsets.only(top: 0.8.h),
        child: Texts.xSmall(text, color: color),
      );
}
