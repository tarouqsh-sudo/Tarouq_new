import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/styles/style.dart';

/// How a [DuelChip] is drawn.
enum DuelChipStyle {
  /// See-through white with dark text: counts and info on the light page.
  light,

  /// The app's green with white text: a host's actions.
  filled,

  /// Pale green with dark text: a host's secondary actions.
  soft,

  /// See-through black with white text: over a picture or the stage.
  dark,

  /// Frosted glass over a picture (the banner): blurs what's behind it.
  glass,

  /// Gold with dark text: the one main action on a picture (start/resume).
  gold,
}

/// A small rounded pill for the duel screen's counts and buttons, sized to
/// its text (no fixed width, so Arabic labels aren't squeezed).
class DuelChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? leading;
  final VoidCallback? onTap;
  final DuelChipStyle style;

  /// A coloured dot before the label (a status, like "live").
  final Color? dot;

  /// The dot breathes (a duel that is live now).
  final bool pulse;

  const DuelChip({
    super.key,
    required this.label,
    this.icon,
    this.leading,
    this.onTap,
    this.style = DuelChipStyle.light,
    this.dot,
    this.pulse = false,
  });

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground, Color border) = switch (style) {
      DuelChipStyle.light => (
          Colors.white.withOpacity(0.78),
          const Color(0xff1E2B2A),
          primaryColor.withOpacity(0.18)
        ),
      DuelChipStyle.filled => (primaryColor, Colors.white, Colors.transparent),
      DuelChipStyle.soft => (
          sevenColor.withOpacity(0.55),
          const Color(0xff1E2B2A),
          Colors.transparent
        ),
      DuelChipStyle.dark => (
          Colors.black.withOpacity(0.5),
          Colors.white,
          Colors.white.withOpacity(0.35)
        ),
      DuelChipStyle.glass => (
          Colors.black.withOpacity(0.26),
          Colors.white,
          Colors.white.withOpacity(0.32)
        ),
      DuelChipStyle.gold => (
          Colors.transparent,
          const Color(0xff3A2A06),
          const Color(0xffFFF1C7).withOpacity(0.9)
        ),
    };
    final lead = leading ??
        (icon == null ? null : Icon(icon, size: 15, color: foreground));
    final gold = style == DuelChipStyle.gold;
    final chip = Material(
      color: background,
      shape: StadiumBorder(side: BorderSide(color: border, width: 0.8)),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: gold
            ? const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xffFFE29A), Color(0xffD9A93F)],
                ),
              )
            : null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.75.h),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dot != null) ...[
                  pulse ? _PulsingDot(color: dot!) : _Dot(color: dot!),
                  SizedBox(width: 1.6.w),
                ],
                if (lead != null) ...[lead, SizedBox(width: 1.4.w)],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ts.bodySmall.copyWith(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0,
                        height: 1.2,
                        color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (gold) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(40),
          boxShadow: [
            BoxShadow(
                color: const Color(0xffD9A93F).withOpacity(0.45),
                blurRadius: 12,
                offset: const Offset(0, 3)),
          ],
        ),
        child: chip,
      );
    }
    if (style == DuelChipStyle.glass) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: chip,
        ),
      );
    }
    return chip;
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, this.glow = 0.6});

  final Color color;
  final double glow;

  @override
  Widget build(BuildContext context) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color.withOpacity(glow), blurRadius: 4 + 4 * glow)
          ],
        ),
      );
}

/// A live dot: its glow comes and goes.
class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color});

  final Color color;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            _Dot(color: widget.color, glow: 0.3 + 0.7 * _c.value),
      );
}
