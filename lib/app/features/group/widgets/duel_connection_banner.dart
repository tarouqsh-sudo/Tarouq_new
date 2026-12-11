import 'dart:async';

import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/services/socket_service.dart';
import 'package:tarouq/core/styles/style.dart';

/// A thin bar at the top of the duel while the socket is reconnecting, and
/// a short "reconnected" after it comes back. Poets also learn that their
/// turn is skipped after 20 s away (guide 05 §3.5).
class DuelConnectionBanner extends StatefulWidget {
  final bool isPoet;

  const DuelConnectionBanner({super.key, this.isPoet = false});

  @override
  State<DuelConnectionBanner> createState() => _DuelConnectionBannerState();
}

class _DuelConnectionBannerState extends State<DuelConnectionBanner> {
  static const _waitingText = Color(0xff8A4B00);
  static const _waitingBackground = Color(0xffFFF1D6);

  StreamSubscription<SocketStatus>? _subscription;
  late SocketStatus _status = SocketService.instance.status;
  late bool _wasConnected = _status == SocketStatus.connected;
  bool _justReconnected = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _subscription = SocketService.instance.statusStream.listen(_onStatus);
  }

  void _onStatus(SocketStatus status) {
    if (!mounted) return;
    setState(() {
      final reconnected = status == SocketStatus.connected &&
          _status != SocketStatus.connected &&
          _wasConnected;
      if (reconnected) {
        _justReconnected = true;
        _hideTimer?.cancel();
        _hideTimer = Timer(const Duration(seconds: 2), () {
          if (mounted) setState(() => _justReconnected = false);
        });
      }
      if (status == SocketStatus.connected) _wasConnected = true;
      _status = status;
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dropped = _wasConnected &&
        (_status == SocketStatus.disconnected ||
            _status == SocketStatus.connecting);
    if (dropped) {
      return _bar(
        icon: Icons.wifi_off_rounded,
        title: 'جارٍ إعادة الاتصال…',
        subtitle: widget.isPoet
            ? 'إذا كان دورك فسيتم تخطيه بعد 20 ثانية من الانقطاع'
            : null,
        foreground: _waitingText,
        background: _waitingBackground,
      );
    }
    if (_justReconnected) {
      return _bar(
        icon: Icons.wifi_rounded,
        title: 'تمت إعادة الاتصال',
        foreground: primaryColor,
        background: primaryColor.withOpacity(0.1),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _bar({
    required IconData icon,
    required String title,
    String? subtitle,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
      color: background,
      child: Row(
        children: [
          Icon(icon, size: 18, color: foreground),
          SizedBox(width: 2.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Texts.xSmall(title, color: foreground),
                if (subtitle != null) Texts.xSmall(subtitle, color: foreground),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
