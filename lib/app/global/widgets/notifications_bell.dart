import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/notifications/cubit/notifications_cubit.dart';

/// The bell icon with the number of unread notifications. The count is
/// refreshed whenever the bell is shown.
class NotificationsBellIcon extends StatefulWidget {
  final double size;

  const NotificationsBellIcon({super.key, this.size = 20});

  @override
  State<NotificationsBellIcon> createState() => _NotificationsBellIconState();
}

class _NotificationsBellIconState extends State<NotificationsBellIcon> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationsCubit>().refreshUnread();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationsCubit, NotificationsState>(
      buildWhen: (a, b) => a.unread.notifications != b.unread.notifications,
      builder: (context, state) {
        final count = state.unread.notifications;
        return Semantics(
          label: count > 0 ? 'الإشعارات، $count غير مقروءة' : 'الإشعارات',
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(Icons.notifications_none_outlined, size: widget.size),
              // On the round button's top-right rim, clear of the bell. Not
              // the left: the profile button is right there. A longer
              // count grows outwards.
              Positioned(
                top: -widget.size * 0.48,
                left: widget.size * 0.58,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: count > 0
                      ? _UnreadBadge(key: ValueKey(count), count: count)
                      : const SizedBox.shrink(key: ValueKey(0)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A red pill with a white ring, so it stands off the dark button.
class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFE5383B),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
              color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        // "99+", not "+99", inside the app's right-to-left layout.
        textDirection: TextDirection.ltr,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1.0,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
