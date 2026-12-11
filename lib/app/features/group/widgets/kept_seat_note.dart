import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/profile/view/switch_role_screen.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';

/// On the duel screen of an account that switched to user while keeping its
/// poet seat here (GroupModel.hasKeptPoetSeat): it watches as audience, and
/// switching back to poet gives it the seat again.
class KeptSeatNote extends StatelessWidget {
  const KeptSeatNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(3.w, 0, 3.w, 1.h),
      padding: EdgeInsets.fromLTRB(3.w, 0.6.h, 1.w, 0.6.h),
      decoration: BoxDecoration(
        color: primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_seat_outlined, size: 18, color: primaryColor),
          SizedBox(width: 2.w),
          Expanded(
            child: Texts.xSmall(
              'مقعدك كشاعر هنا محفوظ، وتتابع المحاورة كجمهور.',
              color: primaryColor,
            ),
          ),
          TextButton(
            onPressed: () => context.go(SwitchRoleScreen.routeName),
            style: TextButton.styleFrom(
              foregroundColor: primaryColor,
              padding: EdgeInsets.symmetric(horizontal: 2.w),
              minimumSize: const Size(44, 36),
            ),
            child: Texts.xSmall('العودة كشاعر', color: primaryColor),
          ),
        ],
      ),
    );
  }
}
