import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tarouq/core/services/presence_service.dart';

/// Green dot while [userId] is online. Watches the user for as long as it
/// is on screen. A chat's header also shows "last seen" ([LastSeenText]).
class PresenceDot extends StatefulWidget {
  final String userId;
  final double size;

  /// Online state from a REST payload, shown until the socket answers.
  final bool? initialOnline;

  /// When they were last online, from the same payload.
  final DateTime? initialLastSeenAt;

  const PresenceDot({
    super.key,
    required this.userId,
    this.size = 12,
    this.initialOnline,
    this.initialLastSeenAt,
  });

  @override
  State<PresenceDot> createState() => _PresenceDotState();
}

class _PresenceDotState extends State<PresenceDot> {
  final _presence = PresenceService.instance;
  StreamSubscription<String>? _sub;

  @override
  void initState() {
    super.initState();
    _presence.seed(widget.userId, widget.initialOnline,
        lastSeenAt: widget.initialLastSeenAt);
    _presence.watch(widget.userId);
    _sub = _presence.changes.where((id) => id == widget.userId).listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(PresenceDot old) {
    super.didUpdateWidget(old);
    if (old.userId != widget.userId) {
      _presence.unwatch(old.userId);
      _presence.watch(widget.userId);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _presence.unwatch(widget.userId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_presence.isOnline(widget.userId) != true) {
      return const SizedBox.shrink();
    }
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: const Color(0xFF2ECC71),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    );
  }
}

/// The line under a chat peer's name (chat-last-seen): "متصل الآن" while
/// they are online, else "آخر ظهور …" from when they were last online
/// (local time), or nothing when that isn't known. Watches the user while
/// on screen and recomputes the text every minute, since it changes as time
/// passes without any server event.
class LastSeenText extends StatefulWidget {
  final String userId;
  final bool? initialOnline;
  final DateTime? initialLastSeenAt;
  final TextStyle? style;

  const LastSeenText({
    super.key,
    required this.userId,
    this.initialOnline,
    this.initialLastSeenAt,
    this.style,
  });

  /// "آخر ظهور": under a minute "الآن", then "منذ N دقيقة" for the first
  /// hour, the same day "اليوم 10:21", "أمس 10:21", and older the date.
  static String format(DateTime lastSeen, {DateTime? now}) {
    now ??= DateTime.now();
    final ago = now.difference(lastSeen);
    if (ago.inSeconds < 60) return 'آخر ظهور الآن';
    if (ago.inMinutes < 60) {
      final m = ago.inMinutes;
      return 'آخر ظهور منذ $m ${m == 1 || m > 10 ? 'دقيقة' : 'دقائق'}';
    }
    // Western digits like the rest of the app, with ص / م.
    final time = '${DateFormat('h:mm').format(lastSeen)} '
        '${lastSeen.hour < 12 ? 'ص' : 'م'}';
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(lastSeen.year, lastSeen.month, lastSeen.day);
    final days = today.difference(day).inDays;
    if (days == 0) return 'آخر ظهور اليوم $time';
    if (days == 1) return 'آخر ظهور أمس $time';
    return 'آخر ظهور ${DateFormat('d/M/yyyy').format(lastSeen)}';
  }

  @override
  State<LastSeenText> createState() => _LastSeenTextState();
}

class _LastSeenTextState extends State<LastSeenText> {
  final _presence = PresenceService.instance;
  StreamSubscription<String>? _sub;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _presence.seed(widget.userId, widget.initialOnline,
        lastSeenAt: widget.initialLastSeenAt);
    _presence.watch(widget.userId);
    _sub = _presence.changes.where((id) => id == widget.userId).listen((_) {
      if (mounted) setState(() {});
    });
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(LastSeenText old) {
    super.didUpdateWidget(old);
    if (old.userId != widget.userId) {
      _presence.unwatch(old.userId);
      _presence.watch(widget.userId);
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _sub?.cancel();
    _presence.unwatch(widget.userId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final online = _presence.isOnline(widget.userId);
    final lastSeen = _presence.lastSeenAt(widget.userId);
    final String? text = online == true
        ? 'متصل الآن'
        : lastSeen == null
            ? null
            : LastSeenText.format(lastSeen);
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: widget.style ??
          TextStyle(
            fontSize: 12,
            color: online == true
                ? const Color(0xFF2ECC71)
                : Colors.grey.shade600,
          ),
    );
  }
}

/// [child] (an avatar) with the online dot on its bottom corner.
class WithPresence extends StatelessWidget {
  final Widget child;
  final String userId;
  final bool? initialOnline;
  final DateTime? initialLastSeenAt;
  final double dotSize;

  /// How far the dot sits inside the corner: a large round picture needs
  /// some, so the dot lands on its edge rather than off it.
  final double inset;

  const WithPresence({
    super.key,
    required this.child,
    required this.userId,
    this.initialOnline,
    this.initialLastSeenAt,
    this.dotSize = 12,
    this.inset = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        PositionedDirectional(
          bottom: inset,
          end: inset,
          child: PresenceDot(
              userId: userId,
              size: dotSize,
              initialOnline: initialOnline,
              initialLastSeenAt: initialLastSeenAt),
        ),
      ],
    );
  }
}
