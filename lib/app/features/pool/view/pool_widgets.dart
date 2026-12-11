import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/app/features/group/view/group_screen.dart';
import 'package:tarouq/app/features/pool/cubit/pool_cubit.dart';
import 'package:tarouq/app/features/pool/view/pool_animations.dart';
import 'package:tarouq/app/features/pool/view/pool_backdrop.dart';
import 'package:tarouq/app/features/pool/view/pool_screen.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/main.dart';

/// The "ابدأ محاورة" section on Home (poets only), above the featured
/// poets: a brand-green card with the calligraphy characters of the group
/// cards, a gold rim that breathes, a cream title, a gold button and a
/// small radar. It follows the pool: while searching it shows the
/// seconds left; on a match it turns gold and asks the poet to accept.
/// Tap opens [PoolScreen].
class PoolHomeCard extends StatefulWidget {
  const PoolHomeCard({super.key});

  @override
  State<PoolHomeCard> createState() => _PoolHomeCardState();
}

class _PoolHomeCardState extends State<PoolHomeCard>
    with TickerProviderStateMixin {
  /// Breathing rim and the radar sweep.
  late final AnimationController _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final poet =
        context.read<ProfileCubit>().getCachedUser()?.accountRole == 'poet';
    if (!poet) return const SizedBox.shrink();
    return BlocBuilder<PoolCubit, PoolState>(
      builder: (context, state) {
        final searching = state.phase == PoolPhase.joining ||
            state.phase == PoolPhase.searching;
        final matched = state.phase == PoolPhase.matched ||
            state.phase == PoolPhase.starting;
        _beat.duration = Duration(milliseconds: matched ? 1000 : 2400);
        if (!_beat.isAnimating) _beat.repeat();
        return Padding(
          padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 2.h),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              context.go(PoolScreen.routeName);
            },
            child: AnimatedBuilder(
              animation: _beat,
              builder: (context, _) => _card(context, state,
                  searching: searching, matched: matched, t: _beat.value),
            ),
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, PoolState state,
      {required bool searching, required bool matched, required double t}) {
    final breathe = 0.5 - 0.5 * math.cos(t * 2 * math.pi);
    final left = state.expiresAt?.difference(DateTime.now()).inSeconds ?? 0;
    final size = state.size ?? 2;
    final title = matched
        ? 'وجدنا لك محاورة!'
        : searching
            ? 'نبحث لك عن شاعر…'
            : 'ابدأ محاورة';
    final subtitle = matched
        ? 'لديك ثوانٍ لقبول المطابقة'
        : searching
            ? '${size == 2 ? 'ثنائية' : 'رباعية'} · بقي ${left < 0 ? 0 : left} ث'
            : 'تحدَّ شاعراً الآن في محاورة ثنائية أو رباعية';
    final action = matched
        ? 'اقبل الآن'
        : searching
            ? 'متابعة البحث'
            : 'ابدأ الآن';
    final accent = matched ? PoolColors.gold : PoolColors.cream;
    // A light sweep crosses the card in the first third of each cycle.
    final sweep = (t / 0.35).clamp(0.0, 1.0);
    return Container(
      height: 120,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: PoolColors.gold
              .withOpacity(matched ? 0.7 + 0.3 * breathe : 0.5 + 0.4 * breathe),
          width: matched ? 2 : 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color:
                PoolColors.gold.withOpacity((matched ? 0.5 : 0.25) * breathe),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Brand green with depth.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xff2A8A83), primaryColor, Color(0xff0E4844)],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
            // A soft light in the top corner.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.9, -1.1),
                  radius: 1.1,
                  colors: [Color(0x33FFF5D8), Color(0x00FFF5D8)],
                ),
              ),
            ),
            // Faint calligraphy behind the text, as on the group cards.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Opacity(
                opacity: 0.22,
                child: Transform.flip(
                  flipX: true,
                  child: Image.asset(AppAssets.cardMask1,
                      fit: BoxFit.fitHeight, height: 120),
                ),
              ),
            ),
            // The light sweep.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1.8 + 3.6 * sweep, -1),
                    end: Alignment(-1.2 + 3.6 * sweep, 1),
                    colors: [
                      Colors.white.withOpacity(0),
                      Colors.white
                          .withOpacity(sweep > 0 && sweep < 1 ? 0.14 : 0),
                      Colors.white.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: accent,
                            fontFamily: AppConstants.appfontFamily2,
                            fontSize: 20.sp,
                            height: 1.15,
                            shadows: const [
                              Shadow(color: Colors.black26, blurRadius: 6),
                            ],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.82),
                            fontSize: 12.5.sp,
                          ),
                        ),
                        const SizedBox(height: 9),
                        PulseGlow(
                          color: PoolColors.gold,
                          radius: 20,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 7),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                colors: matched
                                    ? const [
                                        Color(0xffFFE6A6),
                                        Color(0xffF0B44C)
                                      ]
                                    : const [
                                        Color(0xffF8E3AE),
                                        Color(0xffE6BE6E)
                                      ],
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  action,
                                  style: TextStyle(
                                    color: PoolColors.night,
                                    fontFamily: AppConstants.appfontFamily2,
                                    fontSize: 13.5.sp,
                                    height: 1.1,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward_rounded,
                                    size: 16, color: PoolColors.night),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Beacon(t: t, searching: searching, matched: matched),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The card's live mark: a radar (slow at rest, fast while searching) in a
/// gold ring, or a gold bolt on a match.
class _Beacon extends StatelessWidget {
  const _Beacon(
      {required this.t, required this.searching, required this.matched});

  final double t;
  final bool searching;
  final bool matched;

  @override
  Widget build(BuildContext context) {
    final pulse = 0.5 - 0.5 * math.cos(t * 2 * math.pi);
    return SizedBox.square(
      dimension: 88,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The pool screen's arabesque, turning slowly.
          const OrnateRing(size: 86, opacity: 0.85),
          // A ring rippling out.
          Container(
            width: 54 + 30 * pulse,
            height: 54 + 30 * pulse,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xffD9A84E).withOpacity(0.8 * (1 - pulse)),
                width: 1.8,
              ),
            ),
          ),
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [primaryColor, PoolColors.night],
              ),
              border: Border.all(color: PoolColors.gold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: matched
                ? Transform.scale(
                    scale: 1 + 0.12 * pulse,
                    child: const Icon(Icons.bolt_rounded,
                        color: PoolColors.gold, size: 32),
                  )
                : ClipOval(
                    child: CustomPaint(
                      painter: _MiniRadarPainter(t, fast: searching),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// A small radar sweep: slow at rest, fast while the poet is in the pool.
class _MiniRadarPainter extends CustomPainter {
  _MiniRadarPainter(this.t, {this.fast = false});

  final double t;
  final bool fast;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = PoolColors.cream.withOpacity(0.45);
    canvas.drawCircle(c, r * 0.4, ring);
    canvas.drawCircle(c, r * 0.8, ring);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = SweepGradient(
          colors: [
            PoolColors.gold.withOpacity(0),
            PoolColors.gold.withOpacity(0),
            PoolColors.gold.withOpacity(0.85),
          ],
          stops: const [0, 0.7, 1],
          transform: GradientRotation(t * (fast ? 4 : 2) * math.pi),
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(c, size.width * 0.07, Paint()..color = PoolColors.cream);
  }

  @override
  bool shouldRepaint(covariant _MiniRadarPainter old) =>
      old.t != t || old.fast != fast;
}

/// App-wide reactions to the pool (events come on any screen): opening
/// [PoolScreen] for a match, opening the duel, and notices.
class PoolListener extends StatelessWidget {
  const PoolListener({super.key, required this.child});

  final Widget child;

  static String? _shownMatch;

  @override
  Widget build(BuildContext context) {
    return BlocListener<PoolCubit, PoolState>(
      listener: (context, state) {
        final nav = MyApp.navigatorKey.currentContext;
        if (nav == null) return;
        final pool = PoolScreen.openRoute;
        final poolOpen = pool?.isActive == true;

        // The pool screen shows notices itself.
        final notice = PoolCubit.noticeText(state.notice);
        if (notice != null && !poolOpen) {
          AppSnackbars.showSnackBar(nav, notice, primaryColor);
        }

        // A match while the poet is elsewhere: bring them to accept it.
        if (state.phase == PoolPhase.matched &&
            state.matchId != null &&
            state.matchId != _shownMatch) {
          _shownMatch = state.matchId;
          if (!poolOpen) {
            nav.go(PoolScreen.routeName);
          } else if (pool?.isCurrent != true) {
            Navigator.of(nav).popUntil(
                (r) => r.settings.name == PoolScreen.routeName || r.isFirst);
          }
        }

        if (state.phase == PoolPhase.started && state.groupId != null) {
          final groupId = state.groupId!;
          context.read<PoolCubit>().startedHandled();
          // A pool duel: we are an accepted poet. Its one host is the
          // poet the server names (40a).
          nav.read<GroupCubit>().markPoolDuel(groupId, hostId: state.hostId);
          if (pool != null && pool.isCurrent) {
            // The duel takes the pool screen's place.
            nav.go(GroupScreen.routeName,
                arguments: groupId, replacement: true);
          } else {
            if (pool != null && pool.isActive) {
              Navigator.of(nav).removeRoute(pool);
            }
            nav.go(GroupScreen.routeName, arguments: groupId);
          }
        }
      },
      child: child,
    );
  }
}
