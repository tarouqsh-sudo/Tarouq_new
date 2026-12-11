import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';

class CustomSelectionDialog extends SelectionDialog {
  CustomSelectionDialog(
    List<CountryCode> elements,
    List<CountryCode> favoriteElements, {
    super.key,
    super.showCountryOnly,
    required super.hideHeaderText,
    super.emptySearchBuilder,
    required super.headerAlignment,
    required super.headerTextStyle,
    super.searchDecoration = const InputDecoration(),
    super.searchStyle,
    super.textStyle,
    required super.topBarPadding,
    super.headerText,
    super.boxDecoration,
    super.showFlag,
    super.flagDecoration,
    super.flagWidth = 32,
    super.size,
    super.backgroundColor,
    super.barrierColor,
    super.hideSearch = false,
    super.hideCloseIcon = false,
    super.closeIcon,
  }) : super(
          elements,
          favoriteElements,
        );

  @override
  State<CustomSelectionDialog> createState() => _CustomSelectionDialogState();
}

class _CustomSelectionDialogState extends State<CustomSelectionDialog> {
  late List<CountryCode> filteredElements;

  @override
  void initState() {
    filteredElements = widget.elements;
    super.initState();
  }

  String _convertArabicNumbers(String input) {
    const arabicNumbers = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return input.replaceAllMapped(RegExp(r'[٠-٩]'), (match) {
      return arabicNumbers.indexOf(match.group(0)!).toString();
    });
  }

  void _filterElements(String s) {
    s = _convertArabicNumbers(s).toUpperCase();
    setState(() {
      filteredElements = widget.elements
          .where((e) =>
              e.code!.contains(s) ||
              e.dialCode!.contains(s) ||
              e.name!.toUpperCase().contains(s))
          .toList();
    });
  }

  Widget _buildOption(CountryCode e) {
    return SizedBox(
      width: 400,
      child: Flex(
        direction: Axis.horizontal,
        children: <Widget>[
          if (widget.showFlag!)
            Flexible(
              child: Container(
                margin: Directionality.of(context) == TextDirection.ltr
                    ? const EdgeInsets.only(right: 16.0)
                    : const EdgeInsets.only(left: 16.0),
                decoration: widget.flagDecoration,
                clipBehavior: widget.flagDecoration == null ? Clip.none : Clip.hardEdge,
                child: Image.asset(
                  e.flagUri!,
                  package: 'country_code_picker',
                  width: widget.flagWidth,
                ),
              ),
            ),
          Expanded(
            flex: 4,
            child: Text(
              widget.showCountryOnly! ? e.toCountryStringOnly() : e.toLongString(),
              overflow: TextOverflow.fade,
              style: widget.textStyle,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(0.0),
      child: Container(
        clipBehavior: Clip.hardEdge,
        width: widget.size?.width ?? MediaQuery.of(context).size.width,
        height: widget.size?.height ?? MediaQuery.of(context).size.height * 0.85,
        decoration: widget.boxDecoration ??
            BoxDecoration(
              color: widget.backgroundColor ?? Colors.white,
              borderRadius: const BorderRadius.all(Radius.circular(8.0)),
              boxShadow: [
                BoxShadow(
                  color: widget.barrierColor ?? Colors.grey.withAlpha(255),
                  spreadRadius: 5,
                  blurRadius: 7,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: !widget.hideHeaderText ? widget.topBarPadding : EdgeInsets.zero,
              child: Row(
                mainAxisAlignment: widget.headerAlignment,
                children: [
                  if (!widget.hideHeaderText && widget.headerText != null)
                    Text(
                      widget.headerText!,
                      overflow: TextOverflow.fade,
                      style: widget.headerTextStyle,
                    ),
                  if (!widget.hideCloseIcon)
                    IconButton(
                      padding: const EdgeInsets.all(0),
                      iconSize: 20,
                      icon: widget.closeIcon!,
                      onPressed: () => Navigator.pop(context),
                    ),
                ],
              ),
            ),
            if (!widget.hideSearch)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: TextField(
                  style: widget.searchStyle,
                  decoration: widget.searchDecoration,
                  onChanged: _filterElements,
                ),
              ),
            Expanded(
              child: ListView(
                children: [
                  if (widget.favoriteElements.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...widget.favoriteElements.map((f) => InkWell(
                              onTap: () => Navigator.pop(context, f),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                                child: _buildOption(f),
                              ),
                            )),
                        const Divider(),
                      ],
                    ),
                  if (filteredElements.isEmpty)
                    widget.emptySearchBuilder?.call(context) ??
                        const Center(child: Text('No results found')),
                  ...filteredElements.map((e) => InkWell(
                        onTap: () => Navigator.pop(context, e),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          child: _buildOption(e),
                        ),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}