import 'dart:async';
import 'dart:collection';
import 'dart:ui' as ui;

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/gifts/model/gift_event.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_image.dart';

/// The floating banner for gifts sent in this room (46a): "A → B, gifted X".
/// At most two show at once, the newest on top; the rest wait in a queue.
/// The same gift from the same sender to the same poet within 3 s bumps the
/// banner's "xN" instead of adding one. Silent, and never takes a tap.
class GiftBannerWidget extends StatefulWidget {
  const GiftBannerWidget({super.key});

  @override
  State<GiftBannerWidget> createState() => _GiftBannerWidgetState();
}

class _GiftBannerWidgetState extends State<GiftBannerWidget>
    with TickerProviderStateMixin {
  static const _maxVisible = 2;
  static const _maxQueued = 20;
  static const _maxSeen = 50;
  static const _hold = Duration(milliseconds: 3500);
  static const _comboWindow = Duration(seconds: 3);

  StreamSubscription<GiftEvent>? _sub;
  final _seen = Queue<String>();
  final _queue = Queue<GiftEvent>();

  /// Newest first.
  final _visible = <_Banner>[];

  @override
  void initState() {
    super.initState();
    _sub = context.read<GroupCubit>().giftStream.listen(_onGift);
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final b in _visible) {
      b.dispose();
    }
    super.dispose();
  }

  void _onGift(GiftEvent gift) {
    if (!mounted || _seen.contains(gift.giftEventId)) return;
    _seen.addLast(gift.giftEventId);
    if (_seen.length > _maxSeen) _seen.removeFirst();

    final now = DateTime.now();
    for (final b in _visible) {
      if (!b.leaving &&
          b.gift.comboKey == gift.comboKey &&
          now.difference(b.lastShown) < _comboWindow) {
        setState(() {
          b.count++;
          b.lastShown = now;
        });
        if (b.entered) _holdThenLeave(b);
        return;
      }
    }

    if (_visible.length < _maxVisible) {
      _show(gift);
    } else {
      if (_queue.length == _maxQueued) _queue.removeFirst();
      _queue.addLast(gift);
    }
  }

  void _show(GiftEvent gift) {
    final b = _Banner(
      gift: gift,
      enter: AnimationController(
          vsync: this, duration: const Duration(milliseconds: 600)),
      shine: AnimationController(
          vsync: this, duration: const Duration(milliseconds: 1000)),
      exit: AnimationController(
          vsync: this, duration: const Duration(milliseconds: 350)),
    );
    setState(() => _visible.insert(0, b));
    b.enter.forward().then((_) {
      if (!mounted || b.leaving) return;
      b.entered = true;
      b.shine.forward();
      _holdThenLeave(b);
    });
  }

  /// Leaves [_hold] after it showed or last bumped.
  void _holdThenLeave(_Banner b) {
    b.hold?.cancel();
    b.hold = Timer(_hold, () => _leave(b));
  }

  Future<void> _leave(_Banner b) async {
    if (!mounted || b.leaving) return;
    b.leaving = true;
    await b.exit.forward();
    if (!mounted) return;
    setState(() => _visible.remove(b));
    b.dispose();
    if (_queue.isNotEmpty) _show(_queue.removeFirst());
  }

  @override
  Widget build(BuildContext context) {
    // The pill comes in from the start edge: the right in Arabic.
    final fromStart = Directionality.of(context) == TextDirection.rtl ? 1.2 : -1.2;
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final b in _visible)
              KeyedSubtree(
                key: ValueKey(b.gift.giftEventId),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _animated(b, fromStart),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _animated(_Banner b, double fromStart) {
    final slideIn = CurvedAnimation(
        parent: b.enter,
        curve: const Interval(0, 0.58, curve: Curves.easeOutBack));
    final out = CurvedAnimation(parent: b.exit, curve: Curves.easeIn);
    // The gift pops in 150 ms after the pill starts: 0 → 1.15 → 1.
    final pop = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: 1.15)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 60),
      TweenSequenceItem(
          tween: Tween(begin: 1.15, end: 1.0)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 40),
    ]).animate(CurvedAnimation(
        parent: b.enter, curve: const Interval(0.25, 1.0)));

    return SlideTransition(
      position: Tween(begin: Offset(fromStart, 0), end: Offset.zero)
          .animate(slideIn),
      child: SlideTransition(
        position: Tween(begin: Offset.zero, end: Offset(fromStart, 0))
            .animate(out),
        child: FadeTransition(
          opacity: Tween(begin: 1.0, end: 0.0).animate(out),
          child: _GiftPill(banner: b, pop: pop),
        ),
      ),
    );
  }
}

class _Banner {
  final GiftEvent gift;
  final AnimationController enter;
  final AnimationController shine;
  final AnimationController exit;
  int count = 1;
  DateTime lastShown = DateTime.now();
  bool entered = false;
  bool leaving = false;
  Timer? hold;

  _Banner(
      {required this.gift,
      required this.enter,
      required this.shine,
      required this.exit});

  void dispose() {
    hold?.cancel();
    enter.dispose();
    shine.dispose();
    exit.dispose();
  }
}

/// The frosted-glass pill.
class _GiftPill extends StatelessWidget {
  final _Banner banner;
  final Animation<double> pop;

  const _GiftPill({required this.banner, required this.pop});

  static final _radius = BorderRadius.circular(28);

  @override
  Widget build(BuildContext context) {
    final gift = banner.gift;
    const white = Colors.white;
    final nameStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: white, fontWeight: FontWeight.w700, fontSize: 13, height: 1.2);
    final lineStyle = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: white.withOpacity(0.9), fontSize: 12, height: 1.2);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: _radius,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.18),
              blurRadius: 14,
              offset: const Offset(0, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: _radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: _Shine(
            animation: banner.shine,
            child: Container(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 8, 8),
              decoration: BoxDecoration(
                borderRadius: _radius,
                border: Border.all(color: white.withOpacity(0.25)),
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    primaryColor.withOpacity(0.75),
                    Color.lerp(primaryColor, white, 0.35)!.withOpacity(0.75),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _avatar(gift.sender),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(gift.sender.display,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: nameStyle),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              // Points to the end edge: left in Arabic.
                              child: Icon(Icons.arrow_forward_rounded,
                                  color: white, size: 16),
                            ),
                            _avatar(gift.receiver),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(gift.receiver.display,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: nameStyle),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          // Under the names, past the sender's avatar.
                          padding: const EdgeInsetsDirectional.only(start: 34),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text('أهدى ${gift.giftName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: lineStyle),
                              ),
                              const SizedBox(width: 10),
                              const Icon(Icons.diamond_outlined,
                                  color: white, size: 14),
                              const SizedBox(width: 2),
                              Text('${gift.diamond}', style: lineStyle),
                              if (banner.count > 1) ...[
                                const SizedBox(width: 10),
                                ZoomIn(
                                  key: ValueKey(banner.count),
                                  duration: const Duration(milliseconds: 250),
                                  child: Text('x${banner.count}',
                                      textDirection: TextDirection.ltr,
                                      style: nameStyle?.copyWith(
                                          fontSize: 15,
                                          color: const Color(0xffFFE08A))),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ScaleTransition(
                    scale: pop,
                    child: AppCachedImage(
                        url: gift.giftImage,
                        width: 48,
                        height: 48,
                        fit: BoxFit.contain),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _avatar(GiftPerson p) =>
      AppCachedImage(url: p.image, isCircular: true, radius: 14);
}

/// One diagonal shine across the pill while [animation] runs.
class _Shine extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const _Shine({required this.animation, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        if (!animation.isAnimating) return child!;
        final t = animation.value * 1.6 - 0.3;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withOpacity(0),
              Colors.white.withOpacity(0.35),
              Colors.white.withOpacity(0),
            ],
            stops: [
              (t - 0.12).clamp(0.0, 1.0),
              t.clamp(0.0, 1.0),
              (t + 0.12).clamp(0.0, 1.0),
            ],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}
