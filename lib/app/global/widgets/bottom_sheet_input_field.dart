import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';  // Add this import
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/small_button_with_icon.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:flutter/foundation.dart' as foundation;

class BottomSheetInputField extends StatefulWidget {
  final TextEditingController controller;
  final String placeholder;
  final String buttonTitle;
  final void Function()? buttonOnPressed;
  final bool withEmoji;
  final TextInputType? keyboardType;  // Add this parameter

  const BottomSheetInputField({
    super.key,
    required this.placeholder,
    required this.controller,
    this.withEmoji = true,
    required this.buttonTitle,
    required this.buttonOnPressed,
    this.keyboardType,  // Add this parameter
  });

  @override
  State<BottomSheetInputField> createState() => _BottomSheetInputFieldState();
}

class _BottomSheetInputFieldState extends State<BottomSheetInputField> {
  late TextEditingController _controller;

  bool emojiShowing = false;
  FocusNode focusNode = FocusNode();

  @override
  void initState() {
    _controller = widget.controller;
    focusNode.addListener(() {
      if (focusNode.hasFocus) {
        setState(() => emojiShowing = false);
      }
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 3.w),
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 0.5.h, horizontal: 2.w),
              child: CupertinoTextField.borderless(
                placeholder: widget.placeholder,
                focusNode: focusNode,
                controller: _controller,
                keyboardType: widget.keyboardType,
                inputFormatters: widget.keyboardType == TextInputType.number 
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
              ),
            ),
            Offstage(
              offstage: !emojiShowing,
              child: SizedBox(
                width: 100.w,
                child: EmojiPicker(
                  textEditingController: _controller,
                  config: Config(
                    height: 256,
                    checkPlatformCompatibility: true,
                    emojiViewConfig: EmojiViewConfig(
                      emojiSizeMax: 28 *
                          (foundation.defaultTargetPlatform ==
                                  TargetPlatform.iOS
                              ? 1.20
                              : 1.0),
                    ),
                    viewOrderConfig: const ViewOrderConfig(
                      top: EmojiPickerItem.categoryBar,
                      middle: EmojiPickerItem.emojiView,
                      bottom: EmojiPickerItem.searchBar,
                    ),
                    skinToneConfig: const SkinToneConfig(),
                    categoryViewConfig: const CategoryViewConfig(),
                    bottomActionBarConfig: BottomActionBarConfig(
                        enabled: false,
                        backgroundColor: Colors.white.withOpacity(0.7),
                        buttonColor: primaryColor),
                    searchViewConfig: const SearchViewConfig(),
                  ),
                ),
              ),
            ),
            Card(
              margin: EdgeInsets.zero,
              color: whiteColor,
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    SmallButtonWithIcon(
                        title: widget.buttonTitle,
                        onPressed: widget.buttonOnPressed,
                        icon: const SizedBox.shrink()),
                    const Spacer(),
                    Visibility(
                      visible: widget.withEmoji == true,
                      child: IconButton(
                          onPressed: () {
                            setState(() {
                              emojiShowing = !emojiShowing;
                              if (focusNode.hasFocus) {
                                focusNode.unfocus();
                              }
                            });
                          },
                          icon: Icon(Icons.emoji_emotions_outlined,
                              color: primaryGrayColor)),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
