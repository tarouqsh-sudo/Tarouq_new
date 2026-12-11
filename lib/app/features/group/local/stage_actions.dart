import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:tarouq/app/features/group/bottom_sheets/comment_bottom_sheet.dart';
import 'package:tarouq/app/features/group/bottom_sheets/flashes_bottom_sheet.dart';
import 'package:tarouq/app/features/group/bottom_sheets/gifts_bottom_sheet.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/sheet_util.dart';

/// All the comments, in the sheet (from the chat icon in the comment bar).
void openAllComments(BuildContext context) => showSheet(
    context, const CommentsBottomSheet(),
    isScrollControlled: true);

/// The flash and gift buttons, always on the page: inside the comment bar,
/// at its end, as on a live stream. Both are for anyone in the room:
/// hosts, poets and viewers (47a: the flash is dimmed while a host has
/// turned flashes off).
class FlashGiftButtons extends StatelessWidget {
  const FlashGiftButtons({super.key, required this.group, this.onDark = false});

  final GroupModel group;

  /// On the viewers' dark bar: light icons.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GroupCubit>();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: cubit.flashesEnabled,
          builder: (context, enabled, _) => Opacity(
            opacity: enabled ? 1 : 0.4,
            child: _BarIcon(
              tooltip: 'فلاش',
              icon: Icons.bolt_rounded,
              color: onDark ? Colors.white : primaryColor,
              onTap: () {
                // A host still opens the sheet (its switch is there);
                // anyone else is told why not.
                if (!enabled && !cubit.isHost) {
                  AppSnackbars.showSnackBar(
                      context, 'الفلاشات مغلقة', primaryColor);
                  return;
                }
                showSheet(context, FlashesBottomSheet(group: group),
                    isScrollControlled: true);
              },
            ),
          ),
        ),
        _BarIcon(
          tooltip: 'هدية',
          svg: AppAssets.gift2,
          color: const Color(0xffC9962E),
          onTap: () => showSheet(context, GiftsBottomSheet(group: group),
              isScrollControlled: true),
        ),
      ],
    );
  }
}

class _BarIcon extends StatelessWidget {
  const _BarIcon(
      {required this.tooltip,
      this.svg,
      this.icon,
      required this.color,
      required this.onTap});

  final String tooltip;

  /// An SVG asset, or else a Material [icon].
  final String? svg;
  final IconData? icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 36,
          child: Center(
            child: svg != null
                ? SvgPicture.asset(svg!,
                    height: 21,
                    colorFilter: ColorFilter.mode(color, BlendMode.srcIn))
                : Icon(icon, size: 25, color: color),
          ),
        ),
      ),
    );
  }
}
