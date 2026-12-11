import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';

import '../../../core/styles/style.dart';
import 'code_picker_widget.dart';

// ignore: must_be_immutable
class InputField extends StatefulWidget {
  final String? label;
  final String? hintText;
  final TextStyle? hintTextStyle;
  final TextEditingController? controller;
  final String? initValue;

  final BuildContext? formContext;
  bool obsecure;
  final bool showEye;
  final bool withBorder;
  final FormFieldValidator<String>? validator;
  final Iterable<String>? autofillHints;
  final String? valMessage;
  final Function(String countryDialCode)? onCountryChanged;
  final TextInputType? keyboardType;
  final bool? readOnly;
  final String? suffixImage;
  final String? suffixText;
  final bool? multiLine;
  final void Function()? onTap;
  final void Function(String value)? onChange;
  final Color? fillColor;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? inputTextStyle;
  final String? initDialCode;

  InputField(
      {super.key,
      this.label,
      this.controller,
      this.initValue,
      this.obsecure = false,
      this.formContext,
      this.valMessage,
      this.withBorder = true,
      this.readOnly,
      this.validator,
      this.showEye = false,
      this.autofillHints,
      this.keyboardType,
      this.hintText,
      this.suffixImage,
      this.onCountryChanged,
      this.multiLine = false,
      this.onTap,
      this.fillColor,
      this.hintTextStyle,
      this.suffixText,
      this.inputFormatters,
      this.onChange,
      this.inputTextStyle,
      this.initDialCode});

  @override
  State<InputField> createState() => _InputFieldState();
}

class _InputFieldState extends State<InputField> {
  /// The picker's dial code, for a pasted or autofilled full number.
  late String _dialCode = widget.initDialCode ?? '+966';

  @override
  void initState() {
    if (widget.onCountryChanged != null) {
      widget.onCountryChanged!(widget.initDialCode ?? '+966');
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.suffixImage != null && widget.suffixText != null) {
      assert(false, 'suffixImage != null && suffixText != null is not true');
    }
    if (widget.suffixImage != null && widget.showEye == true) {
      assert(false, 'suffixImage != null && showEye == true is not true');
    }
    if (widget.controller != null && widget.initValue != null) {
      assert(false,
          'widget.controller != null && widget.initValue != null is not true');
    }
    final isPhone = widget.keyboardType == TextInputType.phone;
    final isPassword = widget.showEye;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final icon = _icon();
    final picker = isPhone && widget.onCountryChanged != null
        ? _countryPicker(context)
        : null;
    // A phone number with its code, or a password, laid out left to right
    // like what it holds: in an Arabic layout the icons swap sides too, the
    // code on the left, the phone icon or the eye on the right.
    final flipped = rtl && (picker != null || isPassword);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null)
          Text(widget.label!, style: Ts.bodyMedium.copyWith(color: blackColor)),
        SizedBox(
          width: 100.w,
          child: TextFormField(
            onTap: widget.onTap,
            initialValue: widget.initValue,
            controller: widget.controller,
            onChanged: (String value) {
              if (widget.onChange != null) {
                widget.onChange!(value);
                // widget.controller ??= TextEditingController();
                // widget.controller!.text = value;
              }
            },
            keyboardType: widget.multiLine == true
                ? TextInputType.multiline
                : widget.keyboardType,
            onEditingComplete: () {
              FocusScope.of(widget.formContext!).nextFocus();
            },
            readOnly: widget.onTap != null ? true : widget.readOnly ?? false,
            maxLines: widget.multiLine == true ? null : 1,
            autofillHints: widget.autofillHints ??
                (widget.keyboardType == TextInputType.name
                    ? [AutofillHints.name]
                    : widget.keyboardType == TextInputType.emailAddress
                        ? [AutofillHints.email]
                        : widget.keyboardType == TextInputType.phone
                            ? [AutofillHints.telephoneNumber]
                            : widget.keyboardType == TextInputType.streetAddress
                                ? [AutofillHints.fullStreetAddress]
                                : widget.keyboardType == TextInputType.url
                                    ? [AutofillHints.url]
                                    : widget.keyboardType ==
                                            TextInputType.visiblePassword
                                        ? [AutofillHints.password]
                                        : null),
            obscureText: widget.obsecure,
            inputFormatters: widget.inputFormatters ??
                (isPhone
                    ? <TextInputFormatter>[
                        _PhoneDigitsFormatter(
                            dialCode: picker == null ? null : () => _dialCode)
                      ]
                    : null),
            textAlignVertical: TextAlignVertical.center,
            // A phone number or a password reads left to right in Arabic
            // too: typed and shown in order, the cursor after the last
            // character. A phone without a country picker still sits on the
            // screen's start side, like every other field.
            textDirection: isPhone || isPassword ? TextDirection.ltr : null,
            textAlign: isPhone && picker == null && rtl
                ? TextAlign.right
                : TextAlign.start,
            style: widget.inputTextStyle ??
                Theme.of(context).textTheme.bodySmall!.copyWith(
                      fontFamily: widget.keyboardType == TextInputType.phone ||
                              widget.keyboardType == TextInputType.number
                          ? 'Robot'
                          : null,
                    ),
            decoration: InputDecoration(
              // labelText: widget.label,
              // labelStyle: Ts.bodySmall.copyWith(color: primaryGrayColor),

              // hintText: widget.label,
              isDense: widget.multiLine == true ? true : null,
              hintText: widget.hintText,
              // Where the typing will start, not across the field from it.
              hintTextDirection:
                  isPhone || isPassword ? TextDirection.ltr : null,
              hintStyle: widget.hintTextStyle ??
                  Ts.bodySmall.copyWith(color: primaryColor),

              // "+966 | 501234567 📞" and "•••••• 👁" in either direction.
              // The label above and any error keep the screen's direction.
              suffixIconConstraints: flipped && picker != null
                  ? const BoxConstraints(
                      minWidth: kMinInteractiveDimension,
                      minHeight: kMinInteractiveDimension)
                  : const BoxConstraints(minHeight: 21, minWidth: 21),
              suffixIcon: flipped ? picker : icon,
              prefixIcon: flipped ? icon : picker,
              filled: true,

              // contentPadding: EdgeInsets.only(left: 11, right: 3, top: 14, bottom: 14),
              fillColor: widget.fillColor ?? sixColor,
              contentPadding: EdgeInsets.symmetric(
                  horizontal: 4.w,
                  vertical: widget.multiLine == true
                      ? widget.fillColor == Colors.transparent
                          ? 3.h
                          : 7.h
                      : 0),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              errorStyle: const TextStyle(
                  fontSize: 10,
                  height: 1,
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold),
              focusedErrorBorder: widget.fillColor == Colors.transparent
                  ? InputBorder.none
                  : OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                      borderRadius: BorderRadius.circular(8)),
              enabledBorder: widget.fillColor == Colors.transparent
                  ? InputBorder.none
                  : OutlineInputBorder(
                      borderSide: widget.withBorder
                          ? const BorderSide(color: sevenColor)
                          : BorderSide.none,
                      borderRadius: BorderRadius.circular(8)),
              errorBorder: widget.fillColor == Colors.transparent
                  ? InputBorder.none
                  : OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                      borderRadius: BorderRadius.circular(8)),
              focusedBorder: widget.fillColor == Colors.transparent
                  ? InputBorder.none
                  : OutlineInputBorder(
                      borderSide:
                          const BorderSide(color: primaryColor, width: 2),
                      borderRadius: BorderRadius.circular(8)),
              border: widget.fillColor == Colors.transparent
                  ? InputBorder.none
                  : OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
            ),
            validator: widget.validator ??
                (value) {
                  if (value!.isEmpty) {
                    return widget.valMessage;
                  } else {
                    return null;
                  }
                },
          ),
        ),
      ],
    );
  }

  /// A password field's eye, else the field's icon or text.
  Widget _icon() => widget.showEye
      ? IconButton(
          onPressed: () {
            setState(() {
              widget.obsecure = !widget.obsecure;
            });
          },
          splashRadius: 12,
          icon: Icon(
            widget.obsecure ? Icons.visibility : Icons.visibility_off,
            color: sevenColor,
            size: 22,
          ))
      : IconButton(
          onPressed: null,
          icon: widget.suffixImage != null
              ? widget.suffixImage!.contains('svg')
                  ? SvgPicture.asset(
                      widget.suffixImage!,
                      color: sevenColor,
                    )
                  : Image.asset(
                      widget.suffixImage!,
                      color: sevenColor,
                    )
              : widget.suffixText != null
                  ? Texts.medium(
                      widget.suffixText!,
                      color: blackColor,
                    )
                  : const SizedBox.shrink());

  /// The dial code and its divider, left to right ("+966 |") wherever the
  /// field puts them: in an Arabic layout "+966" otherwise shows as "966+".
  Widget _countryPicker(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
            width: 55,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IgnorePointer(
                    ignoring: widget.readOnly == true,
                    child: CodePickerWidget(
                      padding: EdgeInsetsDirectional.only(start: 2.w),
                      flagWidth: 25,
                      countryFilter: const ['SA', 'AE', 'KW', 'QA', 'BH', 'OM'],
                      onChanged: (CountryCode countryCode) {
                        if (countryCode.dialCode != null) {
                          _dialCode = countryCode.dialCode!;
                          widget.onCountryChanged!(countryCode.dialCode ??
                              widget.initDialCode ??
                              "+966");
                        }
                      },
                      initialSelection: widget.initDialCode ?? 'SA',
                      favorite: [widget.initDialCode ?? 'SA', 'AE'],
                      showDropDownButton: true,
                      showCountryOnly: false,
                      showOnlyCountryWhenClosed: false,
                      showFlagDialog: true,
                      hideMainText: false,
                      showFlagMain: false,
                      searchStyle: Ts.bodySmall.copyWith(
                          color: blackColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 15.px),
                      dialogBackgroundColor: Theme.of(context).cardColor,
                      textStyle: Ts.bodySmall.copyWith(
                          fontFamily: 'Robot',
                          color: blackColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.px),
                    ),
                  ),
                  SizedBox(
                    width: 1.w,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Container(
                      width: 1,
                      color: secondaryColor.withOpacity(.5),
                    ),
                  ),
                ],
              ),
            )),
      );
}

/// Phone digits as typed or pasted: Arabic-Indic (٠-٩) and Persian (۰-۹)
/// digits become 0-9 (they used to be dropped silently), anything else
/// (spaces, dashes, "+") is left out. The cursor stays where it was.
///
/// With [dialCode] (the country picker's), a full international number
/// pasted or autofilled at once ("+966 50 123 4567", "00966…", as iOS
/// suggests the user's own number) loses the code the picker already shows,
/// instead of becoming "966501234567".
class _PhoneDigitsFormatter extends TextInputFormatter {
  final String Function()? dialCode;

  _PhoneDigitsFormatter({this.dialCode});

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    final cursor = newValue.selection.baseOffset;
    final out = StringBuffer();
    var newCursor = 0;
    var plus = false;
    for (var i = 0; i < text.length; i++) {
      if (out.isEmpty && text[i] == '+') plus = true;
      final digit = _asciiDigit(text.codeUnitAt(i));
      if (digit == null) continue;
      out.writeCharCode(digit);
      if (i < cursor) newCursor++;
    }
    var digits = out.toString();

    // Only for many characters at once: typing "00966" key by key stays.
    final code = dialCode?.call().replaceAll('+', '') ?? '';
    if (code.isNotEmpty && text.length - oldValue.text.length > 1) {
      final prefix = plus
          ? code
          : digits.startsWith('00$code')
              ? '00$code'
              : null;
      if (prefix != null && digits.startsWith(prefix)) {
        digits = digits.substring(prefix.length);
        return TextEditingValue(
          text: digits,
          selection: TextSelection.collapsed(offset: digits.length),
        );
      }
    }

    if (digits == text) return newValue;
    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(
          offset: cursor < 0 ? digits.length : newCursor),
    );
  }

  static int? _asciiDigit(int c) {
    if (c >= 0x30 && c <= 0x39) return c; // 0-9
    if (c >= 0x660 && c <= 0x669) return c - 0x660 + 0x30; // ٠-٩
    if (c >= 0x6F0 && c <= 0x6F9) return c - 0x6F0 + 0x30; // ۰-۹
    return null;
  }
}
