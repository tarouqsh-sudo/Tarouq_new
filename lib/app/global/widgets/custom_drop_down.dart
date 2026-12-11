import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

class CustomDropDown<T> extends StatefulWidget {
  final List<T> list;
  final List<T> selectedItems;
  final String label;
  final String hint;
  final double? width;
  final void Function()? iconOnPress;
  final Color iconColor;
  final String? imageIcon;
  final bool isMultiSelect;
  final void Function(List<T> selectedItems)? onSelectItem;

  const CustomDropDown({
    super.key,
    required this.list,
    required this.hint,
    this.width,
    this.iconOnPress,
    this.iconColor = primaryColor,
    required this.selectedItems,
    this.imageIcon,
    required this.label,
    this.isMultiSelect = true,
    this.onSelectItem,
  });

  @override
  State<CustomDropDown<T>> createState() => _CustomDropDownState<T>();
}

class _CustomDropDownState<T> extends State<CustomDropDown<T>> {
  List<dynamic> _selectedItems = [];
  final dropdownState = GlobalKey<FormFieldState>();

  @override
  void initState() {
    _selectedItems = widget.selectedItems;
    if (widget.selectedItems.isNotEmpty) {
      if (widget.onSelectItem != null) {
        widget.onSelectItem!(_selectedItems as List<T>);
      }
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isMultiSelect == false && _selectedItems.length > 1) {
      assert(false,
          'isMultiSelect = true && _selectedItems.length > 1 is not true');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: Ts.bodyMedium.copyWith(color: blackColor),
        ),
        Row(
          children: [
            Expanded(
              child: DropdownButtonHideUnderline(
                key: dropdownState,
                child: DropdownButton2(
                  value: widget.isMultiSelect
                      ? null
                      : _selectedItems.isEmpty
                          ? null
                          : _selectedItems
                              .map(
                                (e) => e.name,
                              )
                              .toList()
                              .join(''),
                  isExpanded: true,
                  //we must keep inChange property to allow user to open the menu cause we set enabled to false below
                  onChanged: (value) {},
                  hint: Text(
                    widget.hint,
                    style: Ts.bodySmall.copyWith(color: primaryColor),
                  ),
                  items: [
                    ...widget.list.map(
                      (item) {
                        dynamic dynamicItem = item;
                        return DropdownMenuItem(
                          enabled: false,
                          value: dynamicItem.name,
                          child: StatefulBuilder(
                            builder: (context, menuSetState) {
                              bool isSelected = false;
                              for (int i = 0; i < _selectedItems.length; i++) {
                                if (_selectedItems[i].id == dynamicItem.id) {
                                  isSelected = true;
                                  break;
                                }
                              }
                              return IgnorePointer(
                                ignoring: !widget.isMultiSelect
                                    ? _selectedItems.isNotEmpty
                                        ? _selectedItems.first.id ==
                                            dynamicItem.id
                                        : false
                                    : false,
                                child: InkWell(
                                  onTap: () {
                                    if (isSelected && widget.isMultiSelect) {
                                      _selectedItems.removeWhere(
                                        (element) =>
                                            element.id == dynamicItem.id,
                                      );
                                    } else {
                                      if (widget.isMultiSelect) {
                                        _selectedItems.add(dynamicItem);
                                      } else {
                                        Navigator.pop(
                                            dropdownState.currentContext!);
                                        _selectedItems.clear();
                                        _selectedItems.add(dynamicItem);
                                      }
                                    }
                                    menuSetState(() {});
                                    //This rebuilds the StatefulWidget to update the button's text
                                    setState(() {});
                                    if (widget.onSelectItem != null) {
                                      widget.onSelectItem!(
                                          _selectedItems as List<T>);
                                    }
                                  },
                                  child: Container(
                                    height: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                        horizontal:
                                            widget.isMultiSelect ? 16.0 : 0),
                                    child: Row(
                                      children: [
                                        if (widget.isMultiSelect)
                                          isSelected
                                              ? const Icon(
                                                  Icons.check_box_outlined)
                                              : const Icon(Icons
                                                  .check_box_outline_blank),
                                        if (widget.isMultiSelect)
                                          const SizedBox(width: 16),
                                        Text(dynamicItem.name,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall!),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    )
                  ],
                  buttonStyleData: ButtonStyleData(
                    height: 6.2.h,
                    padding: EdgeInsetsDirectional.only(end: 4.w),
                    decoration: BoxDecoration(
                      color: sixColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: sevenColor),
                    ),
                  ),
                  iconStyleData: IconStyleData(
                    icon: widget.imageIcon != null
                        ? IconButton(
                            onPressed: null,
                            icon: widget.imageIcon!.contains('svg')
                                ? SvgPicture.asset(AppAssets.dropDownIcon,
                                    width: 13, height: 13, color: sevenColor)
                                : Image.asset(AppAssets.dropDownIcon,
                                    width: 13, height: 13, color: sevenColor))
                        : SvgPicture.asset(AppAssets.dropDownIcon,
                            width: 13, height: 13, color: sevenColor),
                  ),
                  dropdownStyleData: DropdownStyleData(
                      maxHeight: 50.h,
                      // width: 200,
                      // padding: null,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 8,
                      offset: const Offset(00, -5),
                      scrollbarTheme: ScrollbarThemeData(
                          radius: const Radius.circular(8),
                          thickness: WidgetStateProperty.all(6),
                          thumbVisibility: WidgetStateProperty.all(true),
                          interactive: true)),
                  menuItemStyleData: MenuItemStyleData(
                    height: 4.h,
                    padding: const EdgeInsets.only(left: 14, right: 14),
                  ),
                ),
              ),
            ),
            Visibility(
              visible: widget.iconOnPress != null,
              child: IconButton(
                onPressed: widget.iconOnPress,
                icon: const Icon(Icons.add),
                color: widget.iconColor,
              ),
            )
          ],
        ),
        if (_selectedItems.isNotEmpty && widget.isMultiSelect)
          Padding(
            padding: EdgeInsets.only(
              top: 1.3.h,
            ),
            child: Wrap(
              spacing: 1.w,
              runSpacing: 1.6.w,
              children: _selectedItems.map(
                (e) {
                  return Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: primaryColor, width: .4),
                      color: sixColor,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          e.name,
                          style: Ts.bodySmall.copyWith(fontSize: 12.px),
                        ),
                        SizedBox(
                          width: .2.w,
                        ),
                        const Icon(
                          Icons.check_circle_outline,
                          color: primaryColor,
                          size: 12,
                        )
                      ],
                    ),
                  );
                },
              ).toList(),
            ),
          ),
      ],
    );
  }
}
