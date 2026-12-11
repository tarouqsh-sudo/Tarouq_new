import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:animate_do/animate_do.dart' as animate;

class IdButton extends StatefulWidget {
  final String id;
  const IdButton({super.key, required this.id});

  @override
  State<IdButton> createState() => _IdButtonState();
}

class _IdButtonState extends State<IdButton> {
  bool clipped = false;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        elevation: 0,
        backgroundColor: whiteColor,
        minimumSize: const Size(100, 20),
        padding: const EdgeInsets.all(6),
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: primaryColor, width: 0.5),
          borderRadius: BorderRadius.all(Radius.circular(5)),
        ),
      ),
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: widget.id));
        setState(() => clipped = true);
      },
      icon: clipped
          ? animate.ElasticIn(child: const Icon(Icons.check, size: 18))
          : animate.Flash(
              delay: const Duration(seconds: 1),
              child: SvgPicture.asset(AppAssets.clipboard,
                  height: 2.h, color: primaryColor),
            ),
      label: Texts.xSmall('ID: ${widget.id}',
          style: const TextStyle(fontFamily: 'ROBOTO')),
    );
  }
}
