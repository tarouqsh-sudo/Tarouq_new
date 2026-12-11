import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/models/duel_intro.dart';
import 'package:tarouq/app/features/group/models/group_model.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/styles/style.dart';

/// For a few seconds after a duel starts: the poets in turn order, who
/// starts, and how many verses each sings in a row. A tap closes it.
/// Put it straight in the duel screen's top Stack.
class DuelIntroOverlay extends StatefulWidget {
  const DuelIntroOverlay({super.key});

  @override
  State<DuelIntroOverlay> createState() => _DuelIntroOverlayState();
}

class _DuelIntroOverlayState extends State<DuelIntroOverlay> {
  StreamSubscription<DuelIntro>? _subscription;
  DuelIntro? _intro;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _subscription = context.read<GroupCubit>().introStream.listen((intro) {
      if (!mounted) return;
      setState(() => _intro = intro);
      _hideTimer?.cancel();
      _hideTimer = Timer(const Duration(seconds: 4), _hide);
    });
  }

  void _hide() {
    if (mounted) setState(() => _intro = null);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final intro = _intro;
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: intro == null,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: intro == null
              ? const SizedBox.shrink()
              : GestureDetector(
                  key: ValueKey(intro),
                  behavior: HitTestBehavior.opaque,
                  onTap: _hide,
                  child: ColoredBox(
                    color: Colors.black54,
                    child: Center(child: _card(intro)),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _card(DuelIntro intro) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 7.w),
      padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Texts.large('بدأت المحاورة', color: primaryColor),
          SizedBox(height: 2.5.h),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 5.w,
            runSpacing: 2.h,
            children: [
              for (var i = 0; i < intro.poets.length; i++)
                _poet(intro.poets[i], i + 1,
                    first: intro.poets[i].id == intro.firstPoetId),
            ],
          ),
          SizedBox(height: 2.5.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Texts.xSmall(
              intro.versesInARow == 2
                  ? 'بيتان لكل شاعر في دوره'
                  : intro.versesInARow == 1
                      ? 'بيت واحد لكل شاعر في دوره'
                      : '${intro.versesInARow} أبيات لكل شاعر في دوره',
              color: primaryColor,
            ),
          ),
          SizedBox(height: 1.5.h),
          Texts.xSmall('اضغط للمتابعة', color: Colors.grey.shade600),
        ],
      ),
    );
  }

  Widget _poet(GroupMember poet, int order, {required bool first}) {
    final image = poet.userImage;
    final hasImage = image != null && image.isNotEmpty;
    return SizedBox(
      width: 26.w,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 8.w,
                backgroundColor: first ? primaryColor : Colors.grey.shade400,
                backgroundImage: hasImage ? NetworkImage(image) : null,
                child: hasImage
                    ? null
                    : Icon(Icons.person_rounded,
                        color: Colors.white, size: 9.w),
              ),
              PositionedDirectional(
                top: -4,
                start: -4,
                child: CircleAvatar(
                  radius: 11,
                  backgroundColor: first ? thirdColor : Colors.white,
                  child: Text('$order',
                      style: TextStyle(
                          color: first ? primaryColor : Colors.grey.shade800,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          SizedBox(height: 1.h),
          Text(
            poet.userName ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Ts.bodySmall.copyWith(
                fontSize: 13, height: 1.2, color: Colors.grey.shade900),
          ),
          if (first) ...[
            SizedBox(height: 0.6.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 2),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Texts.xSmall('يبدأ', color: Colors.white),
            ),
          ],
        ],
      ),
    );
  }
}
