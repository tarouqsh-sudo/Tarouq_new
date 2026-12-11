import 'dart:ui';

class AccountSectionItemModel {
  String? title;
  String? iconImage;
  Color? colorTitleAndIcon;
  void Function()? onTap;

  AccountSectionItemModel(
      {required this.title,
      required this.iconImage,
      required this.onTap,
      this.colorTitleAndIcon});
}
