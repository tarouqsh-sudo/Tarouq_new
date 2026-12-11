import 'package:flutter/material.dart';

/// A soft ripple from the next thing to press in a duel: the mic when I can
/// record, خلوها while the crowd chants on my turn. It's drawn outside the
/// child and takes no room.
class NextStepGlow extends StatefulWidget {
  const NextStepGlow({
    super.key,
    required this.active,
    required this.diameter,
    required this.color,
    required this.child,
  });

  final bool active;

  /// The round button's size: the ripple starts at its edge.
  final double diameter;
  final Color color;
  final Widget child;

  @override
  State<NextStepGlow> createState() => _NextStepGlowState();
}

class _NextStepGlowState extends State<NextStepGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _ripple.repeat();
  }

  @override
  void didUpdateWidget(NextStepGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_ripple.isAnimating) {
      _ripple.repeat();
    } else if (!widget.active && _ripple.isAnimating) {
      _ripple.reset();
    }
  }

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final widest = widget.diameter * 1.7;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        if (widget.active)
          Positioned.fill(
            child: IgnorePointer(
              child: OverflowBox(
                minWidth: 0,
                minHeight: 0,
                maxWidth: widest,
                maxHeight: widest,
                child: AnimatedBuilder(
                  animation: _ripple,
                  builder: (context, _) {
                    final t = Curves.easeOut.transform(_ripple.value);
                    final size = widget.diameter * (1 + 0.7 * t);
                    // A ring, not just a disc: most of a disc hides behind
                    // the button, and a busy background swallows the rest.
                    return Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.color.withOpacity(0.25 * (1 - t)),
                        border: Border.all(
                          color: widget.color.withOpacity(0.9 * (1 - t)),
                          width: 2.5,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}
