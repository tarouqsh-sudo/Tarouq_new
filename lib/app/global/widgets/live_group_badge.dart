import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

/// Tags on a group card: "مباشر" while the duel runs (Laravel's `is_live`,
/// with the poets and audience in the live room), "محاورة عشوائية" for a
/// pool duel and "انتهت" once a pool duel has finished.
class LiveGroupBadge extends StatelessWidget {
  final GroupModel group;

  const LiveGroupBadge({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      if (group.isLive && !group.isFinishedPool) _live(),
      if (group.isPool) const GroupTag.pool(),
      if (group.isFinishedPool) GroupTag('انتهت', Colors.grey.shade700),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 1.w, runSpacing: 0.5.h, children: chips);
  }

  Widget _live() => Container(
        padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
            ),
            SizedBox(width: 1.w),
            Texts.xSmall('مباشر', color: Colors.white),
            if (group.activePoetsCount > 0) ...[
              SizedBox(width: 1.5.w),
              const Icon(Icons.mic, size: 12, color: Colors.white),
              Texts.xSmall('${group.activePoetsCount}', color: Colors.white),
            ],
            if (group.audienceCount > 0) ...[
              SizedBox(width: 1.5.w),
              const Icon(Icons.person, size: 12, color: Colors.white),
              Texts.xSmall('${group.audienceCount}', color: Colors.white),
            ],
          ],
        ),
      );
}

/// A small rounded tag with white text.
class GroupTag extends StatelessWidget {
  final String text;
  final Color color;

  const GroupTag(this.text, this.color, {super.key});

  /// "محاورة عشوائية": a duel made by the matchmaking pool.
  const GroupTag.pool({super.key})
      : text = 'محاورة عشوائية',
        color = primaryColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.3.h),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Texts.xSmall(text, color: Colors.white),
      );
}
