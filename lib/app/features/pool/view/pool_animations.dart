import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tarouq/core/utils/app_image.dart';

/// Radar used while searching: rings ripple out from the center and a
/// soft beam sweeps around, with [seats] empty places orbiting slowly.
class PoolRadar extends StatefulWidget {
  const PoolRadar({
    super.key,
    required this.size,
    required this.center,
    this.seats = 0,
    this.color = Colors.white,
    this.active = true,
  });

  final double size;
  final Widget center;

  /// Places still to fill (poets we are looking for).
  final int seats;
  final Color color;

  /// Idle: slow breathing glow only, no sweep or ripples.
  final bool active;

  @override
  State<PoolRadar> createState() => _PoolRadarState();
}

class _PoolRadarState extends State<PoolRadar> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  /// The empty seats orbit once every 24 s.
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox.square(
      dimension: s,
      child: AnimatedBuilder(
        animation: Listenable.merge([_c, _orbit]),
        builder: (context, _) {
          final t = _c.value;
          final orbit = s * 0.40;
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(s),
                painter: _RadarPainter(t, widget.color, widget.active),
              ),
              if (widget.active)
                for (var i = 0; i < widget.seats; i++)
                  Transform.translate(
                    offset: Offset.fromDirection(
                      _orbit.value * 2 * math.pi +
                          i * 2 * math.pi / widget.seats -
                          math.pi / 2,
                      orbit,
                    ),
                    child: _EmptySeat(color: widget.color, t: t, index: i),
                  ),
              Transform.scale(
                // Breathing center.
                scale: 1 + 0.04 * math.sin(t * 2 * math.pi),
                child: widget.center,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.t, this.color, this.active);

  final double t;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.width / 2;

    // Static guide circles.
    final guide = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withOpacity(0.10);
    for (final f in const [0.40, 0.70, 0.98]) {
      canvas.drawCircle(c, maxR * f, guide);
    }

    if (!active) {
      // Idle: one soft glow that breathes.
      final b = 0.5 + 0.5 * math.sin(t * 2 * math.pi);
      canvas.drawCircle(
        c,
        maxR * (0.36 + 0.05 * b),
        Paint()
          ..color = color.withOpacity(0.10 + 0.08 * b)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
      return;
    }

    // Sweep beam.
    final sweep = Paint()
      ..shader = SweepGradient(
        colors: [
          color.withOpacity(0),
          color.withOpacity(0),
          color.withOpacity(0.22),
        ],
        stops: const [0, 0.75, 1],
        transform: GradientRotation(t * 2 * math.pi),
      ).createShader(Rect.fromCircle(center: c, radius: maxR));
    canvas.drawCircle(c, maxR * 0.98, sweep);

    // Three ripples, a third of a cycle apart.
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      final r = maxR * (0.22 + 0.76 * Curves.easeOut.transform(p));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - p) + 0.5
          ..color = color.withOpacity(0.55 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) =>
      old.t != t || old.active != active || old.color != color;
}

class _EmptySeat extends StatelessWidget {
  const _EmptySeat({required this.color, required this.t, required this.index});

  final Color color;
  final double t;
  final int index;

  @override
  Widget build(BuildContext context) {
    final blink = 0.5 + 0.5 * math.sin((t + index * 0.3) * 2 * math.pi);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.08 + 0.08 * blink),
        border: Border.all(color: color.withOpacity(0.35 + 0.35 * blink)),
      ),
      child: Icon(Icons.person_search_rounded,
          size: 20, color: color.withOpacity(0.6 + 0.4 * blink)),
    );
  }
}

/// A ring that drains from full to empty between now and [until].
/// Turns [urgentColor] in the last 5 seconds.
class CountdownRing extends StatefulWidget {
  const CountdownRing({
    super.key,
    required this.until,
    required this.total,
    this.size = 72,
    this.stroke = 5,
    this.color = Colors.white,
    this.urgentColor = const Color(0xffFF6B5E),
    this.child,
  });

  final DateTime until;
  final Duration total;
  final double size;
  final double stroke;
  final Color color;
  final Color urgentColor;

  /// Shown in the middle; defaults to the seconds left.
  final Widget? child;

  @override
  State<CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<CountdownRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 1))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final leftMs = widget.until.difference(DateTime.now()).inMilliseconds;
        final frac =
            (leftMs / widget.total.inMilliseconds).clamp(0.0, 1.0).toDouble();
        final secs = (leftMs / 1000).ceil().clamp(0, 999);
        final urgent = secs <= 5;
        final color = urgent ? widget.urgentColor : widget.color;
        // Tick pulse in the last seconds.
        final pulse = urgent ? 1 + 0.08 * (1 - _c.value) : 1.0;
        return Transform.scale(
          scale: pulse,
          child: SizedBox.square(
            dimension: widget.size,
            child: CustomPaint(
              painter: _RingPainter(frac, color, widget.stroke),
              child: Center(
                child: widget.child ??
                    Text(
                      '$secs',
                      style: TextStyle(
                        color: color,
                        fontSize: widget.size * 0.34,
                        fontWeight: FontWeight.bold,
                        height: 1,
                      ),
                    ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.frac, this.color, this.stroke);

  final double frac;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
      r,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color.withOpacity(0.18),
    );
    canvas.drawArc(
      r,
      -math.pi / 2,
      -2 * math.pi * frac, // drains counter-clockwise
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.frac != frac || old.color != color;
}

/// Scales gently up and down with a glow, to draw the eye to a button.
class PulseGlow extends StatefulWidget {
  const PulseGlow({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.enabled = true,
    this.radius = 30,
  });

  final Widget child;
  final Color color;
  final bool enabled;
  final double radius;

  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_c.value);
        return Transform.scale(
          scale: 1 + 0.035 * v,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: [
                BoxShadow(
                  color: widget.color.withOpacity(0.15 + 0.30 * v),
                  blurRadius: 10 + 14 * v,
                  spreadRadius: 1 + 3 * v,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// A poet's round photo, or their initial when there is none.
class PoolAvatar extends StatelessWidget {
  const PoolAvatar({
    super.key,
    required this.name,
    this.image,
    this.radius = 30,
    this.ring,
  });

  final String name;
  final String? image;
  final double radius;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final url = image ?? '';
    final initial = name.trim().isEmpty ? '؟' : name.trim().characters.first;
    final photo = url.isEmpty
        ? CircleAvatar(
            radius: radius,
            backgroundColor: const Color(0xff2F6E69),
            child: Text(initial,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: radius * 0.8,
                    fontWeight: FontWeight.bold)),
          )
        : SizedBox.square(
            dimension: radius * 2,
            child: AppCachedImage(url: url, isCircular: true, radius: radius),
          );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ring ?? Colors.white70, width: 2.5),
      ),
      child: photo,
    );
  }
}
