import 'dart:async';

import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/pool/cubit/pool_cubit.dart';
import 'package:tarouq/app/features/pool/view/pool_animations.dart';
import 'package:tarouq/app/features/pool/view/pool_backdrop.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_image.dart';

/// Everything about the matchmaking pool on one screen: pick 2 or 4
/// poets, search (radar), accept or decline the match, then the duel opens.
///
/// Pool events reach [PoolListener] on any screen; it opens this screen
/// when a match comes in elsewhere.
class PoolScreen extends StatefulWidget {
  const PoolScreen({super.key});

  static const String routeName = '/PoolScreen';

  /// This screen's route while it is open, so [PoolListener] can tell
  /// whether to open it and can replace it with the duel.
  static ModalRoute<dynamic>? openRoute;

  @override
  State<PoolScreen> createState() => _PoolScreenState();
}

class _PoolScreenState extends State<PoolScreen> {
  int _size = 2;
  ModalRoute<dynamic>? _route;

  static const _bgTop = PoolColors.night;
  static const _accent = PoolColors.gold;

  /// Hacen, the app's display face, for headlines.
  static const display = AppConstants.appfontFamily2;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    PoolScreen.openRoute = _route;
  }

  @override
  void dispose() {
    if (PoolScreen.openRoute == _route) PoolScreen.openRoute = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PoolCubit, PoolState>(
      listenWhen: (a, b) => a.phase != b.phase,
      listener: (context, state) {
        if (state.phase == PoolPhase.matched) HapticFeedback.heavyImpact();
        if (state.phase == PoolPhase.starting) HapticFeedback.mediumImpact();
      },
      builder: (context, state) {
        final locked = state.phase == PoolPhase.matched ||
            state.phase == PoolPhase.starting;
        return PopScope(
          // The accept window is short: stay here until it is decided.
          canPop: !locked,
          child: Scaffold(
            extendBodyBehindAppBar: true,
            backgroundColor: PoolColors.night,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              foregroundColor: Colors.white,
              automaticallyImplyLeading: !locked,
              // Beside the back button, clear of the arch.
              centerTitle: false,
              titleSpacing: locked ? 16 : 0,
              title: Text('ابدأ محاورة',
                  style: TextStyle(
                      color: PoolColors.cream,
                      fontFamily: display,
                      fontSize: 18.sp)),
            ),
            body: PoolBackdrop(
              child: SafeArea(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 450),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.94, end: 1.0).animate(a),
                      child: child,
                    ),
                  ),
                  child: switch (state.phase) {
                    PoolPhase.idle || PoolPhase.started => _IdleView(
                        key: const ValueKey('idle'),
                        size: _size,
                        notice: PoolCubit.noticeText(state.notice),
                        onSize: (s) => setState(() => _size = s),
                        onStart: () => context.read<PoolCubit>().join(_size),
                      ),
                    PoolPhase.joining || PoolPhase.searching => _SearchView(
                        key: const ValueKey('search'),
                        state: state,
                      ),
                    PoolPhase.matched || PoolPhase.starting => _MatchView(
                        key: ValueKey('match-${state.matchId}'),
                        state: state,
                      ),
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ idle

class _IdleView extends StatelessWidget {
  const _IdleView({
    super.key,
    required this.size,
    required this.onSize,
    required this.onStart,
    this.notice,
  });

  final int size;
  final ValueChanged<int> onSize;
  final VoidCallback onStart;
  final String? notice;

  @override
  Widget build(BuildContext context) {
    return _PhaseLayout(
      children: [
        SizedBox(height: 2.h),
        PoolRadar(
          size: 62.w,
          active: false,
          center: const _MeEmblem(),
        ),
        FadeInUp(
          duration: const Duration(milliseconds: 500),
          child: Text(
            'نطابقك مع شعراء متاحين الآن',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: PoolColors.cream,
                fontFamily: _PoolScreenState.display,
                fontSize: 19.sp),
          ),
        ),
        SizedBox(height: 0.8.h),
        FadeInUp(
          delay: const Duration(milliseconds: 80),
          duration: const Duration(milliseconds: 500),
          child: Text(
            'اختر نظام المحاورة، ثم لديك ١٥ ثانية لقبول المطابقة',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 14.sp),
          ),
        ),
        SizedBox(height: 3.h),
        Row(
          children: [
            for (final (i, s) in const [2, 4].indexed) ...[
              if (i > 0) SizedBox(width: 4.w),
              Expanded(
                child: FadeInUp(
                  delay: Duration(milliseconds: 160 + i * 90),
                  duration: const Duration(milliseconds: 500),
                  child: _ModeCard(
                    size: s,
                    selected: size == s,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSize(s);
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
        if (notice != null) ...[
          SizedBox(height: 2.5.h),
          _NoticeCard(text: notice!),
        ],
      ],
      footerFollows: true,
      footer: FadeInUp(
        delay: const Duration(milliseconds: 320),
        duration: const Duration(milliseconds: 500),
        child: PulseGlow(
          color: _PoolScreenState._accent,
          child: _PrimaryButton(
            label: 'ابدأ البحث',
            icon: Icons.radar_rounded,
            onPressed: onStart,
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard(
      {required this.size, required this.selected, required this.onTap});

  final int size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const accent = _PoolScreenState._accent;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: selected ? 1.0 : 0.95,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: EdgeInsets.symmetric(vertical: 2.2.h, horizontal: 3.w),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withOpacity(0.16)
                : Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? accent : Colors.white24,
              width: selected ? 2 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                        color: accent.withOpacity(0.25),
                        blurRadius: 16,
                        spreadRadius: 1)
                  ]
                : const [],
          ),
          child: Column(
            children: [
              _SeatsIcon(
                  count: size, color: selected ? accent : PoolColors.cream),
              SizedBox(height: 1.2.h),
              Text(size == 2 ? 'ثنائية' : 'رباعية',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold)),
              SizedBox(height: 0.3.h),
              Text(size == 2 ? 'شاعران وجهاً لوجه' : 'أربعة شعراء بالتناوب',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12.sp)),
            ],
          ),
        ),
      ),
    );
  }
}

/// One avatar per poet: 2 face to face, or 4 in a square.
class _SeatsIcon extends StatelessWidget {
  const _SeatsIcon({required this.count, required this.color});

  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final d = count == 2 ? 40.0 : 26.0;
    Widget seat() => Container(
          width: d,
          height: d,
          margin: EdgeInsets.all(count == 2 ? 5 : 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.14),
            border: Border.all(color: color, width: 1.6),
          ),
          child: Icon(Icons.person_rounded, size: d * 0.62, color: color),
        );
    final pair =
        Row(mainAxisSize: MainAxisSize.min, children: [seat(), seat()]);
    return SizedBox(
      height: 66,
      child: Center(
        child: count == 2
            ? pair
            : Column(mainAxisSize: MainAxisSize.min, children: [pair, pair]),
      ),
    );
  }
}

/// The poet at the centre of the radar, inside the turning arabesque:
/// their photo, or the app's default avatar when they have none. While
/// searching, the 60 s countdown drains around it in gold.
class _MeEmblem extends StatelessWidget {
  const _MeEmblem({this.until});

  /// While searching: a gold ring draining towards the end of the search.
  final DateTime? until;

  @override
  Widget build(BuildContext context) {
    final me = context.read<ProfileCubit>().getCachedUser();
    final photo = me?.image ?? '';
    final d = 24.w;
    return SizedBox.square(
      dimension: 40.w,
      child: Stack(
        alignment: Alignment.center,
        children: [
          OrnateRing(size: 40.w),
          if (until != null)
            CountdownRing(
              until: until!,
              total: const Duration(seconds: 60),
              size: d + 16,
              stroke: 3.5,
              color: _PoolScreenState._accent,
              child: const SizedBox.shrink(),
            ),
          Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: PoolColors.teal,
              border: Border.all(color: _PoolScreenState._accent, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: _PoolScreenState._accent.withOpacity(0.30),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: photo.isEmpty
                // The app's default avatar, as elsewhere for users with
                // no photo.
                ? SvgPicture.asset(
                    AppAssets.personNotFillIcon,
                    width: 11.w,
                    height: 11.w,
                    colorFilter: const ColorFilter.mode(
                        PoolColors.cream, BlendMode.srcIn),
                  )
                : ClipOval(
                    child: AppCachedImage(
                      url: photo,
                      width: d - 5,
                      height: d - 5,
                      fit: BoxFit.cover,
                      isCircular: true,
                      radius: (d - 5) / 2,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- search

class _SearchView extends StatelessWidget {
  const _SearchView({super.key, required this.state});

  final PoolState state;

  @override
  Widget build(BuildContext context) {
    final size = state.size ?? 2;
    final joining = state.phase == PoolPhase.joining;
    final notice = PoolCubit.noticeText(state.notice);
    return _PhaseLayout(
      children: [
        SizedBox(height: 1.h),
        PoolRadar(
          size: 72.w,
          seats: size - 1,
          color: Colors.white,
          center: _MeEmblem(until: joining ? null : state.expiresAt),
        ),
        _AnimatedDots(
          text: joining ? 'جاري الانضمام' : 'نبحث لك عن شاعر',
          style: TextStyle(
              color: PoolColors.cream,
              fontFamily: _PoolScreenState.display,
              fontSize: 19.sp),
        ),
        SizedBox(height: 1.2.h),
        Wrap(
          spacing: 2.w,
          runSpacing: 1.h,
          alignment: WrapAlignment.center,
          children: [
            _Chip(
                icon: Icons.groups_rounded,
                text: size == 2 ? 'ثنائية · شاعران' : 'رباعية · ٤ شعراء'),
            if (!joining && state.expiresAt != null)
              _SecondsChip(until: state.expiresAt!),
            if (state.position != null)
              _Chip(
                  icon: Icons.format_list_numbered_rtl_rounded,
                  text: 'ترتيبك ${state.position}'),
          ],
        ),
        if (notice != null) ...[
          SizedBox(height: 2.h),
          _NoticeCard(text: notice),
        ],
        // Leave the stage (carpet and its mic) in view.
        SizedBox(height: 16.h),
        const _Tips(),
      ],
      footer: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Colors.white54),
          shape: const StadiumBorder(),
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 1.4.h),
        ),
        onPressed: () => context.read<PoolCubit>().leave(),
        icon: const Icon(Icons.close_rounded),
        label: const Text('إلغاء البحث'),
      ),
    );
  }
}

/// Short lines that rotate while the poet waits.
class _Tips extends StatefulWidget {
  const _Tips();

  @override
  State<_Tips> createState() => _TipsState();
}

class _TipsState extends State<_Tips> {
  static const _tips = [
    'يمكنك مغادرة هذه الشاشة، وسنعيدك إليها عند إيجاد محاورة',
    'عند المطابقة لديك ١٥ ثانية للقبول',
    'لكل شاعر ٢٠ ثانية ليبدأ دوره',
    'إذا رفض أحد المطابقة تعود إلى مقدمة قائمة الانتظار',
  ];

  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) setState(() => _i = (_i + 1) % _tips.length);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 6.h,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position:
                Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(a),
            child: c,
          ),
        ),
        child: Row(
          key: ValueKey(_i),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lightbulb_outline_rounded,
                color: _PoolScreenState._accent, size: 18),
            SizedBox(width: 2.w),
            Flexible(
              child: Text(_tips[_i],
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13.sp)),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedDots extends StatefulWidget {
  const _AnimatedDots({super.key, required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_AnimatedDots> createState() => _AnimatedDotsState();
}

class _AnimatedDotsState extends State<_AnimatedDots> {
  int _n = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 450), (_) {
      if (mounted) setState(() => _n = (_n + 1) % 4);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Fixed width for the dots so the text doesn't shift.
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(widget.text, style: widget.style),
        SizedBox(
          width: 28,
          child: Text('.' * _n, style: widget.style),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------- match

class _MatchView extends StatelessWidget {
  const _MatchView({super.key, required this.state});

  final PoolState state;

  @override
  Widget build(BuildContext context) {
    final myId = context.read<ProfileCubit>().getCachedUser()?.id.toString();
    final starting = state.phase == PoolPhase.starting;
    final accepted = state.acceptedIds.length;
    final total = state.poets.length;
    return _PhaseLayout(
      children: [
        // Inside the arch, below its top.
        SizedBox(height: 9.h),
        ElasticIn(
          duration: const Duration(milliseconds: 900),
          child: Column(
            children: [
              Text(
                starting ? 'اكتمل القبول!' : 'وجدنا لك محاورة!',
                style: TextStyle(
                    color: PoolColors.cream,
                    fontFamily: _PoolScreenState.display,
                    fontSize: 24.sp),
              ),
              SizedBox(height: 0.4.h),
              Text(
                starting
                    ? 'نجهّز لكم المجلس'
                    : 'المجلس جاهز، اقبل قبل نهاية الوقت',
                style: TextStyle(color: Colors.white70, fontSize: 13.sp),
              ),
            ],
          ),
        ),
        SizedBox(height: 2.5.h),
        _PoetsGrid(
          poets: state.poets,
          acceptedIds: state.acceptedIds,
          myId: myId,
          deadline: starting ? null : state.acceptDeadline,
        ),
        SizedBox(height: 2.h),
        if (starting)
          Column(
            children: [
              const SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                    color: _PoolScreenState._accent, strokeWidth: 3),
              ),
              SizedBox(height: 1.5.h),
              _AnimatedDots(
                text: 'جاري تجهيز المجلس',
                style: TextStyle(color: Colors.white, fontSize: 15.sp),
              ),
            ],
          )
        else
          Text('قبل $accepted من $total',
              style: TextStyle(color: Colors.white70, fontSize: 13.sp)),
      ],
      footer: starting
          ? const SizedBox.shrink()
          : Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: state.iAccepted
                    ? _AnimatedDots(
                        key: const ValueKey('waiting'),
                        text: 'بانتظار الآخرين',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold),
                      )
                    : PulseGlow(
                        key: const ValueKey('accept'),
                        color: _PoolScreenState._accent,
                        child: _PrimaryButton(
                          label: 'قبول',
                          icon: Icons.check_rounded,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.read<PoolCubit>().accept();
                          },
                        ),
                      ),
              ),
              SizedBox(height: 0.5.h),
              if (!state.iAccepted)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white70),
                  onPressed: () => context.read<PoolCubit>().decline(),
                  child: Text('رفض', style: TextStyle(fontSize: 15.sp)),
                ),
            ]),
    );
  }
}

/// The matched poets: 2 face to face across the countdown medallion, or 4
/// in a square around it.
class _PoetsGrid extends StatelessWidget {
  const _PoetsGrid({
    required this.poets,
    required this.acceptedIds,
    required this.myId,
    this.deadline,
  });

  final List<Map<String, dynamic>> poets;
  final List<String> acceptedIds;
  final String? myId;

  /// The accept deadline, counted down in the medallion between them.
  final DateTime? deadline;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      for (final (i, p) in poets.indexed)
        ZoomIn(
          delay: Duration(milliseconds: 150 + i * 120),
          duration: const Duration(milliseconds: 450),
          child: _PoetTile(
            name: p['name']?.toString() ?? 'شاعر',
            label: p['id']?.toString() == myId
                ? 'أنت'
                : (p['name']?.toString() ?? 'شاعر'),
            image: p['image']?.toString(),
            accepted: acceptedIds.contains(p['id']?.toString()),
          ),
        ),
    ];
    final emblem = ZoomIn(
      delay: const Duration(milliseconds: 380),
      child: _CountdownMedallion(deadline: deadline),
    );
    if (tiles.length <= 2) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (tiles.isNotEmpty) tiles[0],
          emblem,
          if (tiles.length > 1) tiles[1],
        ],
      );
    }
    // Four: a square of poets around the medallion.
    return SizedBox(
      height: 34.h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 30.w,
            runSpacing: 4.h,
            children: [for (final t in tiles) SizedBox(width: 28.w, child: t)],
          ),
          emblem,
        ],
      ),
    );
  }
}

/// Gold arabesque medallion between the poets with the seconds left to
/// accept (a spinner while the duel is being set up).
class _CountdownMedallion extends StatelessWidget {
  const _CountdownMedallion({this.deadline});

  final DateTime? deadline;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: PoolColors.night.withOpacity(0.9),
              boxShadow: [
                BoxShadow(
                  color: PoolColors.gold.withOpacity(0.3),
                  blurRadius: 22,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          const OrnateRing(size: 80, opacity: 0.9),
          if (deadline != null)
            CountdownRing(
              until: deadline!,
              total: const Duration(seconds: 15),
              size: 60,
              stroke: 5,
              color: _PoolScreenState._accent,
            )
          else
            const SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                  color: PoolColors.gold, strokeWidth: 3),
            ),
        ],
      ),
    );
  }
}

class _PoetTile extends StatelessWidget {
  const _PoetTile({
    required this.name,
    required this.label,
    required this.image,
    required this.accepted,
  });

  final String name;
  final String label;
  final String? image;
  final bool accepted;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xff5BE49B);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            PoolAvatar(
              name: name,
              image: image,
              radius: 9.w,
              ring: accepted ? green : Colors.white38,
            ),
            PositionedDirectional(
              bottom: -2,
              end: -2,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (c, a) =>
                    ScaleTransition(scale: a, child: c),
                child: accepted
                    ? Container(
                        key: const ValueKey('ok'),
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                            color: green, shape: BoxShape.circle),
                        child: const Icon(Icons.check_rounded,
                            size: 16, color: Colors.white),
                      )
                    : Container(
                        key: const ValueKey('wait'),
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                            color: Colors.white24, shape: BoxShape.circle),
                        child: const Icon(Icons.hourglass_top_rounded,
                            size: 16, color: Colors.white),
                      ),
              ),
            ),
          ],
        ),
        SizedBox(height: 1.h),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: Colors.white,
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                // Readable over the carpet.
                shadows: const [
                  Shadow(color: Colors.black87, blurRadius: 6),
                  Shadow(color: Colors.black54, blurRadius: 12),
                ])),
      ],
    );
  }
}

// ---------------------------------------------------------------- shared

/// Scrollable content with the phase's actions pinned at the bottom, so a
/// notice never pushes them off screen.
class _PhaseLayout extends StatelessWidget {
  const _PhaseLayout(
      {required this.children,
      required this.footer,
      this.footerFollows = false});

  final List<Widget> children;
  final Widget footer;

  /// The actions sit right under the content while it fits, leaving the
  /// floor free; only when it doesn't are they pinned at the bottom.
  final bool footerFollows;

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 6.w),
      child: Column(children: children),
    );
    return Column(
      children: [
        if (footerFollows) Flexible(child: content) else Expanded(child: content),
        Padding(
          padding: EdgeInsets.fromLTRB(6.w, footerFollows ? 3.h : 1.h, 6.w, 2.h),
          child: footer,
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton(
      {required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 70.w,
      height: 6.5.h,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: _PoolScreenState._accent,
          foregroundColor: _PoolScreenState._bgTop,
          shape: const StadiumBorder(),
          textStyle: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}

/// Seconds left in the search, ticking.
class _SecondsChip extends StatefulWidget {
  const _SecondsChip({required this.until});

  final DateTime until;

  @override
  State<_SecondsChip> createState() => _SecondsChipState();
}

class _SecondsChipState extends State<_SecondsChip> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(DateTime.now()).inSeconds;
    return _Chip(icon: Icons.timer_outlined, text: '${left < 0 ? 0 : left} ث');
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.7.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white70),
          SizedBox(width: 1.5.w),
          Text(text, style: TextStyle(color: Colors.white, fontSize: 13.sp)),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ShakeX(
      from: 6,
      duration: const Duration(milliseconds: 500),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.4.h),
        decoration: BoxDecoration(
          color: const Color(0xffFF6B5E).withOpacity(0.16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xffFF6B5E).withOpacity(0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded,
                color: Color(0xffFFB4AB), size: 20),
            SizedBox(width: 2.5.w),
            Expanded(
              child: Text(text,
                  style: TextStyle(color: Colors.white, fontSize: 13.sp)),
            ),
          ],
        ),
      ),
    );
  }
}
