import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/utils/app_enums.dart';

import '../../../../core/styles/style.dart';
import '../../../global/widgets/texts.dart';

class SelectMediaWidget extends StatefulWidget {
  final String mediaIcon;
  final MediaType mediaType;

  final String mediaTitle;
  final void Function(File fileSelected) onSelect;

  const SelectMediaWidget(
      {super.key,
      required this.mediaIcon,
      required this.mediaTitle,
      required this.onSelect,
      required this.mediaType});

  @override
  State<SelectMediaWidget> createState() => _SelectMediaWidgetState();
}

class _SelectMediaWidgetState extends State<SelectMediaWidget> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final ImagePicker picker = ImagePicker();
        XFile? media;
        if (widget.mediaType == MediaType.imageGallery) {
          media = await picker.pickImage(source: ImageSource.gallery);
        } else if (widget.mediaType == MediaType.videoGallery) {
          media = await picker.pickVideo(source: ImageSource.gallery);
        } else if (widget.mediaType == MediaType.videoCamera) {
          media = await picker.pickVideo(source: ImageSource.camera);
        } else {
          media = await picker.pickImage(source: ImageSource.camera);
        }
        if (media != null) {
          widget.onSelect(File(media.path));
          setState(() {});
        }
      },
      child: Column(
        children: [
          const Divider(
            color: sixColor,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1, horizontal: 10),
            child: Row(
              children: [
                Image.asset(widget.mediaIcon, width: 20, height: 20),
                SizedBox(
                  width: 7.w,
                ),
                Texts.headlineMedium(widget.mediaTitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
