import 'package:flutter/cupertino.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/debouncer.dart';

class CustomSearchField extends StatefulWidget {
  final Function(String)? onSearch;
  final VoidCallback? onClear;
  final String? currentTab;
  final TextEditingController? controller;

  const CustomSearchField({
    super.key,
    this.onSearch,
    this.onClear,
    this.currentTab,
    this.controller,
  });

  @override
  State<CustomSearchField> createState() => _CustomSearchFieldState();
}

class _CustomSearchFieldState extends State<CustomSearchField> {
  late final Debouncer _debouncer;

  @override
  void initState() {
    super.initState();
    _debouncer = Debouncer();
  }

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }

  void _handleSearch(String value) {
    if (widget.onSearch != null) {
      _debouncer.call(() => widget.onSearch!(value));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 3.w),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.controller ?? TextEditingController(),
        builder: (context, value, child) {
          final bool hasText = value.text.isNotEmpty;
          return CupertinoTextField(
            controller: widget.controller,
            placeholder: _getPlaceholder(),
            style: Ts.bodySmall.copyWith(fontSize: 15.sp),
            padding: EdgeInsets.symmetric(vertical: 0.5.h, horizontal: 2.w),
            onChanged: _handleSearch,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(50),
                border: Border.all(color: primaryColor)),
            suffix: SizedBox(
              child: GestureDetector(
                onTap: hasText ? widget.onClear : null,
                child: Container(
                  decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(20)),
                  padding:
                      EdgeInsets.symmetric(horizontal: 5.w, vertical: 0.8.h),
                  child: Texts.small(
                    hasText ? 'مسح' : 'ابحث',
                    color: whiteColor,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _getPlaceholder() {
    switch (widget.currentTab) {
      // The server matches the exact id first, then names (and @username
      // for people). Phone numbers no longer match.
      case 'groups':
        return 'ابحث باسم المجموعة أو رقمها';
      case 'posts':
        return 'ابحث في المنشورات';
      case 'poets':
        return 'ابحث بالاسم أو @المعرف أو الرقم';
      default:
        return 'ابحث في المجموعات والشعراء';
    }
  }
}
