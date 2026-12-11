import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';

/// A poet's seat in the column above the mic button: their picture in a
/// ring, with their turn order on its edge and their name under it. The
/// poet whose turn it is glows gold, with what they do now (their turn,
/// recording, sending) as a small badge on the picture. [PoetSeat.empty] is
/// a seat still waiting for its poet.
class PoetSeat extends StatefulWidget {
  const PoetSeat({
    super.key,
    required String this.username,
    this.imageUrl,
    this.isActive = false,
    this.isAway = false,
    this.activity,
    this.onTap,
    this.onLongPress,
    this.showRemoveButton = false,
    this.onRemove,
    this.order,
    this.compact = false,
  }) : isEmpty = false;

  const PoetSeat.empty({super.key, this.compact = false})
      : username = null,
        imageUrl = null,
        isActive = false,
        isAway = false,
        activity = null,
        onTap = null,
        onLongPress = null,
        showRemoveButton = false,
        onRemove = null,
        order = null,
        isEmpty = true;

  final String? username;
  final String? imageUrl;

  /// Their turn now.
  final bool isActive;

  /// Dropped off during a duel (grace period): dimmed, with a clock.
  final bool isAway;

  /// 32a: the active poet's mic, `recording` or `uploading`.
  final String? activity;

  /// Their profile.
  final VoidCallback? onTap;

  /// A host blocks them (41a).
  final VoidCallback? onLongPress;

  /// A host removes them, after confirming.
  final bool showRemoveButton;
  final VoidCallback? onRemove;

  final bool isEmpty;

  /// Their place in the turn order (1 sings first).
  final int? order;

  /// Four seats in a row: a smaller picture, and the name on up to two
  /// lines, so a long name isn't cut where the names differ.
  final bool compact;

  /// The picture's size, ring included.
  static const double size = 42;

  @override
  State<PoetSeat> createState() => _PoetSeatState();
}

class _PoetSeatState extends State<PoetSeat>
    with SingleTickerProviderStateMixin {
  static const _gold = Color(0xffF2D27E);
  static const _red = Color(0xffD93A3A);
  static const _seatGold = Color(0xffB8862B);

  // The active poet's ring breathes, so the eye finds whose turn it is.
  // Made in initState, not lazily: a seat that was never active would
  // otherwise create it first in dispose(), when the ticker can't look up
  // its TickerMode any more.
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    if (widget.isActive) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(PoetSeat old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.isActive && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap ??
          (widget.showRemoveButton ? () => _confirmRemove(context) : null),
      onLongPress: widget.onLongPress,
      // Away: the picture fades (with its clock); the name stays readable.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(opacity: widget.isAway ? 0.55 : 1, child: _picture()),
          const SizedBox(height: 3),
          _name(),
        ],
      ),
    );
  }

  /// The picture in its ring, with the badges on its edge.
  Widget _picture() {
    final size = widget.compact ? 34.0 : PoetSeat.size;
    final active = widget.isActive;
    final empty = widget.isEmpty;
    final ring = AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_pulse.value);
        return Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(active ? 2.2 : 1.8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: active
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xffFFE9A8), Color(0xffC9A04A)])
                : null,
            color: active
                ? null
                : empty
                    ? Colors.white.withOpacity(0.7)
                    : Colors.white,
            border: null,
            boxShadow: [
              BoxShadow(
                color: active
                    ? _gold.withOpacity(0.35 + 0.35 * t)
                    : Colors.black.withOpacity(0.12),
                blurRadius: active ? 8 + 8 * t : 5,
                spreadRadius: active ? 1 + 1.5 * t : 0,
                offset: active ? Offset.zero : const Offset(0, 2),
              ),
            ],
          ),
          child: child,
        );
      },
      child: empty
          ? Icon(Icons.event_seat_rounded,
              size: 18, color: _seatGold.withOpacity(0.85))
          : ClipOval(child: _face(size)),
    );
    // An open seat: a dashed gold ring, waiting for its poet.
    final shown = empty
        ? CustomPaint(
            foregroundPainter:
                _DashedRing(color: _seatGold.withOpacity(0.8), width: 1.4),
            child: ring)
        : ring;
    final order = widget.order;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        shown,
        if (order != null && !widget.isAway)
          PositionedDirectional(
            bottom: -3,
            end: -3,
            child: _badge(
              color: active ? _gold : primaryColor,
              child: Text('$order',
                  style: TextStyle(
                      fontSize: 9,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      color: active ? const Color(0xff3A2A06) : Colors.white)),
            ),
          ),
        if (widget.isAway)
          PositionedDirectional(
            bottom: -3,
            end: -3,
            child: _badge(
              color: Colors.orange,
              child: const Icon(Icons.schedule, size: 10, color: whiteColor),
            ),
          ),
        // What the poet whose turn it is does now: their turn (mic),
        // recording (a red dot), sending (upload).
        if (active && !empty)
          PositionedDirectional(
            top: -3,
            end: -3,
            child: _badge(
              color: const Color(0xff3A2C0C),
              border: _gold,
              child: Icon(_activityIcon().$1,
                  size: 10, color: _activityIcon().$2),
            ),
          ),
        if (widget.showRemoveButton)
          PositionedDirectional(
            top: -6,
            start: -6,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _confirmRemove(context),
              child: Padding(
                // A bigger target than the badge.
                padding: const EdgeInsets.all(3),
                child: _badge(
                  color: Colors.red.shade600,
                  child:
                      const Icon(Icons.close, size: 10, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _badge(
          {required Color color, Color? border, required Widget child}) =>
      Container(
        width: 16,
        height: 16,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: border ?? Colors.white, width: 1.2),
        ),
        child: child,
      );

  Widget _face(double size) {
    final placeholder = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff3F8F88), primaryColor],
        ),
      ),
      child: Icon(Icons.person_rounded, size: size * 0.6, color: whiteColor),
    );
    final url = widget.imageUrl;
    if (url == null || url.isEmpty) return placeholder;
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      width: size,
      height: size,
      placeholder: (_, __) => placeholder,
      errorWidget: (_, __, ___) => placeholder,
    );
  }

  /// On the carpet: a dark pill under the picture, so the name reads over
  /// the carpet's pattern.
  Widget _name() {
    final empty = widget.isEmpty;
    final active = widget.isActive;
    final compact = widget.compact;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        empty ? 'شاغر' : widget.username!,
        maxLines: compact ? 2 : 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Ts.bodySmall.copyWith(
          fontSize: compact ? 8.5.sp : 10.sp,
          height: 1.15,
          letterSpacing: 0,
          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          color: empty
              ? _seatGold
              : active
                  ? _gold
                  : Colors.white,
        ),
      ),
    );
  }

  (IconData, Color) _activityIcon() => switch (widget.activity) {
        'recording' => (Icons.fiber_manual_record_rounded, _red),
        'uploading' => (Icons.upload_rounded, _gold),
        _ => (Icons.mic_rounded, _gold),
      };

  void _confirmRemove(BuildContext context) {
    AppDialogs.generalDialog(
      context,
      title: "تنبيه",
      contentText: "هل تريد إزالة هذا الشاعر من المحاورة؟",
      firstButtonText: "نعم",
      secondButtonText: "لا",
      firstButtonFunc: () {
        widget.onRemove?.call();
        context.pop();
      },
    );
  }
}

/// A dashed circle just inside the box: an open seat's ring.
class _DashedRing extends CustomPainter {
  _DashedRing({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    final rect = (Offset.zero & size).deflate(width / 2);
    const dashes = 14;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRing old) =>
      old.color != color || old.width != width;
}
