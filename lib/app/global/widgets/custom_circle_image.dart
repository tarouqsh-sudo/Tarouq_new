import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/utils/app_assets.dart';

import '../../../../../core/styles/style.dart';

class CustomCircleImage extends StatefulWidget {
  final String networkImage;
  final double size;
  final bool withBorder;
  final void Function(File? image)? onSelectImage;

  /// 39a: the current picture can be removed: a badge on it, then the
  /// placeholder until saved (`remove_image=1`). Picking a new one wins.
  final VoidCallback? onRemoveImage;

  const CustomCircleImage(
      {super.key,
      required this.networkImage,
      required this.size,
      this.withBorder = true,
      this.onSelectImage,
      this.onRemoveImage});

  @override
  State<CustomCircleImage> createState() => _CustomCircleImageState();
}

class _CustomCircleImageState extends State<CustomCircleImage> {
  File imageSelected = File('');

  /// The current picture was removed (not saved yet).
  bool _removed = false;

  String get _currentUrl => _removed ? '' : widget.networkImage;

  /// The picked file, else the picture at [_currentUrl], else the
  /// placeholder. A picture that fails to load falls back to it too (39a:
  /// a replaced picture's old URL is deleted and answers 404). Cached by
  /// URL, and a new picture always has a new URL.
  Widget _picture() {
    if (imageSelected.path.isNotEmpty) {
      return Image.file(imageSelected, fit: BoxFit.cover);
    }
    final url = _currentUrl;
    if (url.isEmpty) return _placeholder();
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, __) => _placeholder(),
      errorWidget: (_, __, ___) => _placeholder(),
    );
  }

  static Widget _placeholder() =>
      Image.asset(AppAssets.fillLogo, fit: BoxFit.cover);

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: widget.size,
          height: widget.size,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: Color(0xff7c94b6),
            borderRadius: BorderRadius.all(Radius.circular(50.0)),
          ),
          // The ring is drawn over the picture, as before.
          foregroundDecoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(50.0)),
            border: widget.withBorder
                ? Border.all(
                    color: secondaryColor,
                    width: widget.onSelectImage != null ? 3.0 : 6.0)
                : null,
          ),
          child: _picture(),
        ),
        if (widget.onSelectImage != null)
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: () async {
                  final ImagePicker picker = ImagePicker();
                  // 39a: the server takes 5 MB at most, so a phone photo
                  // is scaled down first.
                  XFile? image = await picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1080,
                      maxHeight: 1080,
                      imageQuality: 85);
                  if (image != null) {
                    widget.onSelectImage!(File(image.path));
                    imageSelected = File(image.path);
                    setState(() {});
                  }
                },
                child: Container(
                  width: widget.onSelectImage != null
                      ? (widget.size - 4.0)
                      : (widget.size - 7.0),
                  height: widget.onSelectImage != null
                      ? (widget.size - 4.0)
                      : (widget.size - 7.0),
                  decoration: BoxDecoration(
                    color: blackColor.withOpacity(.5),
                    borderRadius: const BorderRadius.all(Radius.circular(50.0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset(AppAssets.cameraIcon),
                      const SizedBox(
                        height: 8,
                      ),
                      Texts.small('تعديل الصورة',
                          style: TextStyle(fontSize: 10.px, color: whiteColor))
                    ],
                  ),
                ),
              ),
              if (imageSelected.path.isNotEmpty ||
                  (widget.onRemoveImage != null && _currentUrl.isNotEmpty))
                GestureDetector(
                  onTap: () {
                    if (imageSelected.path.isNotEmpty) {
                      // Drop the picked picture.
                      imageSelected = File('');
                      if (widget.onSelectImage != null) {
                        widget.onSelectImage!(null);
                      }
                    } else {
                      // Remove the current one.
                      _removed = true;
                      widget.onRemoveImage!();
                    }
                    setState(() {});
                  },
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                        color: Colors.grey[200], shape: BoxShape.circle),
                    child: SvgPicture.asset(
                      AppAssets.deleteIcon,
                      width: 13,
                      height: 13,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
