import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';

/// How strongly the night tint covers the arena art.
const double _artTint = 0.40;

/// Pool screen palette: Tarouq teal at night, lantern gold, majlis cream.
abstract class PoolColors {
  static const night = Color(0xff0A2F2C);
  static const teal = primaryColor;
  static const gold = Color(0xffF4D58D);
  static const cream = thirdColor;
}

/// The night-majlis backdrop: a poet in the circle (slow drift), fading
/// into Tarouq teal, calligraphy down both sides and lantern embers
/// rising.
class PoolBackdrop extends StatefulWidget {
  const PoolBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<PoolBackdrop> createState() => _PoolBackdropState();
}

class _PoolBackdropState extends State<PoolBackdrop>
    with TickerProviderStateMixin {
  /// Ken Burns drift on the photo.
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat(reverse: true);

  /// Embers rising.
  late final AnimationController _embers = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  /// The audience's clapping cycle (each poet claps a whole number of
  /// times per cycle, so the loop is seamless).
  late final AnimationController _claps = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _drift.dispose();
    _embers.dispose();
    _claps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: PoolColors.night),
        // The background art, full screen, drifting slowly.
        ClipRect(
          child: AnimatedBuilder(
            animation: _drift,
            builder: (context, child) {
              final v = Curves.easeInOut.transform(_drift.value);
              return Transform.scale(
                scale: 1.02 + 0.03 * v,
                alignment: Alignment(0.1 - 0.2 * v, 0),
                child: child,
              );
            },
            child: Image.asset(
              AppAssets.poolArena,
              fit: BoxFit.cover,
              width: size.width,
              height: size.height,
            ),
          ),
        ),
        // Night tint: darker under the app bar, lighter around the radar,
        // and solid enough at the bottom for the text and buttons.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                PoolColors.night.withOpacity(0.80 * _artTint),
                PoolColors.night.withOpacity(0.45 * _artTint),
                PoolColors.night.withOpacity(0.55 + 0.15 * _artTint),
                PoolColors.night.withOpacity(0.80 + 0.10 * _artTint),
              ],
              stops: const [0, 0.32, 0.6, 1],
            ),
          ),
        ),
        // The room's applause as gold sound bars along the foot.
        IgnorePointer(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _claps,
              builder: (context, _) => CustomPaint(
                size: Size.infinite,
                painter: ApplauseWavesPainter(_claps.value),
              ),
            ),
          ),
        ),
        // Calligraphy down both sides, as on the app's other screens.
        IgnorePointer(
          child: Opacity(
            opacity: 0.10,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: size.height * 0.08,
                  right: -size.width * 0.30,
                  height: size.height * 0.50,
                  child: _tinted(AppAssets.arabicDecorationUpImage),
                ),
                Positioned(
                  bottom: 0,
                  left: -size.width * 0.30,
                  height: size.height * 0.50,
                  child: _tinted(AppAssets.arabicDecorationDownImage),
                ),
              ],
            ),
          ),
        ),
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _embers,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: _EmberPainter(_embers.value),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }

  static Widget _tinted(String asset) => ColorFiltered(
        colorFilter: const ColorFilter.mode(PoolColors.cream, BlendMode.srcIn),
        child: Image.asset(asset, fit: BoxFit.fitHeight),
      );
}

/// Soft gold sparks drifting up, like lantern embers.
class _EmberPainter extends CustomPainter {
  _EmberPainter(this.t);

  final double t;

  static final _seeds = List.generate(16, (i) {
    final r = math.Random(i * 7919 + 3);
    return (
      x: r.nextDouble(),
      phase: r.nextDouble(),
      speed: 0.6 + r.nextDouble() * 0.8,
      size: 1.2 + r.nextDouble() * 2.2,
      sway: 6 + r.nextDouble() * 14,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in _seeds) {
      final p = (t * s.speed + s.phase) % 1;
      final y = size.height * (1 - p);
      final x =
          size.width * s.x + math.sin((p + s.phase) * 2 * math.pi) * s.sway;
      // Fade in at the bottom, out near the top.
      final a = math.sin(p * math.pi) * 0.55;
      canvas.drawCircle(
        Offset(x, y),
        s.size * 2.6,
        Paint()
          ..color = PoolColors.gold.withOpacity(a * 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        Offset(x, y),
        s.size,
        Paint()..color = PoolColors.gold.withOpacity(a),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EmberPainter old) => old.t != t;
}

/// The arabesque frame (as on group creation), turning slowly in gold.
class OrnateRing extends StatefulWidget {
  const OrnateRing({
    super.key,
    required this.size,
    this.opacity = 0.55,
    this.color = PoolColors.gold,
  });

  final double size;
  final double opacity;
  final Color color;

  @override
  State<OrnateRing> createState() => _OrnateRingState();
}

class _OrnateRingState extends State<OrnateRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _c,
      child: Opacity(
        opacity: widget.opacity,
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(widget.color, BlendMode.srcIn),
          child: Image.asset(
            AppAssets.frameImageGroup,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

/// The room's applause along the foot of the screen: thin gold sound bars
/// rising and falling like a voice meter, over a warm glow from the stage.
/// Each bar moves a whole number of times per cycle, so the loop is
/// seamless; neighbours move together, so it reads as waves.
class ApplauseWavesPainter extends CustomPainter {
  ApplauseWavesPainter(this.t);

  /// 0..1 through the cycle.
  final double t;

  static const int _bars = 34;
  static final List<_Bar> _set = _make();

  static List<_Bar> _make() {
    final r = math.Random(7);
    return List.generate(_bars, (i) {
      final x = (i + 0.5) / _bars;
      // Low under the button in the middle, rising towards the sides.
      final reach = 0.4 + 0.6 * math.pow((2 * x - 1).abs(), 1.4);
      return _Bar(
        x: x,
        reach: reach * (0.75 + 0.25 * r.nextDouble()),
        beats: 2 + r.nextInt(3),
        phase: x * 1.6 + r.nextDouble() * 0.25,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final floor = h * 0.985;
    final maxH = h * 0.14;

    // The stage's warm light on the floor.
    final glow = Rect.fromCenter(
        center: Offset(w / 2, h * 0.97), width: w * 1.4, height: h * 0.26);
    canvas.drawOval(
      glow,
      Paint()
        ..shader = RadialGradient(colors: [
          PoolColors.gold.withOpacity(0.20),
          PoolColors.gold.withOpacity(0.0),
        ]).createShader(glow),
    );

    final barW = w / _bars * 0.42;
    for (final b in _set) {
      final v = 0.5 + 0.5 * math.sin(2 * math.pi * (b.beats * t + b.phase));
      final bh = maxH * b.reach * (0.18 + 0.82 * v);
      final cx = b.x * w;
      final rect = Rect.fromLTRB(cx - barW / 2, floor - bh, cx + barW / 2, floor);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(barW / 2)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              PoolColors.gold.withOpacity(0.55),
              PoolColors.gold.withOpacity(0.05),
            ],
          ).createShader(rect),
      );
      // A bright cap on each bar.
      canvas.drawCircle(Offset(cx, floor - bh), barW * 0.55,
          Paint()..color = PoolColors.cream.withOpacity(0.25 + 0.35 * v));
    }
  }

  @override
  bool shouldRepaint(covariant ApplauseWavesPainter old) => old.t != t;
}

class _Bar {
  const _Bar(
      {required this.x,
      required this.reach,
      required this.beats,
      required this.phase});

  /// 0..1 across the screen.
  final double x;

  /// How tall it can get, 0..1 of the band.
  final double reach;

  /// Rises per cycle.
  final int beats;
  final double phase;
}
