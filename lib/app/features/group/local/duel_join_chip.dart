import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

/// Under the host's controls: "انضم الآن" (joins as a viewer; poets only
/// get a seat by invitation), or, for a seat asked for before that, a small
/// card saying the request waits for the host. Both fill the
/// seat column's width, words wrapping, so they never spill out of it.
class DuelJoinChip extends StatelessWidget {
  const DuelJoinChip({super.key, required this.group});

  final GroupModel group;

  static const _amber = Color(0xffB07A12);

  @override
  Widget build(BuildContext context) {
    if (group.isRequested) return _requested();
    return _JoinButton(group: group);
  }

  Widget _requested() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xffFFF7E3).withOpacity(0.96),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xffE7C27A), width: 1),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 6,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
                color: Color(0xffF6E2B3), shape: BoxShape.circle),
            child: const Icon(Icons.hourglass_top_rounded,
                size: 15, color: _amber),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تم إرسال طلبك',
                    style: TextStyle(
                        fontSize: 10.sp,
                        height: 1.15,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xff6B4A08))),
                Text('بانتظار موافقة المضيف',
                    style: TextStyle(
                        fontSize: 8.5.sp,
                        height: 1.15,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w600,
                        color: _amber)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.group});

  final GroupModel group;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primaryColor,
      borderRadius: BorderRadius.circular(12),
      elevation: 2,
      shadowColor: Colors.black26,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          if (await context.isGuestUser() ?? false) {
            return;
          }
          if (!context.mounted) return;
          context
              .read<GroupCubit>()
              .joinGroup(group.id, role: "user", fromGroupScreen: true);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(AppAssets.addPeople,
                  height: 14,
                  colorFilter:
                      const ColorFilter.mode(Colors.white, BlendMode.srcIn)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  "انضم الآن",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10.sp,
                      height: 1.15,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w800,
                      color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
