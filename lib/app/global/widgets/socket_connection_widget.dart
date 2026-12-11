import 'dart:async';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/repo/group_socket_repo.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/dependencies.dart';
import 'package:tarouq/core/services/socket_service.dart';

class GroupSocketStatus extends StatefulWidget {
  const GroupSocketStatus({super.key});

  @override
  State<GroupSocketStatus> createState() => _GroupSocketStatusState();
}

class _GroupSocketStatusState extends State<GroupSocketStatus> with SingleTickerProviderStateMixin {
  late Timer _connectionCheckTimer;
  bool _isConnected = false;
  bool _showAnimation = false;
  late AnimationController _animationController;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    
    // Setup animation controller
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    
    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(_animationController)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() {
            _showAnimation = false;
          });
        }
      });
    
    // Check connection status periodically
    _connectionCheckTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final socketRepo = getIt<GroupSocketRepo>();
      
      // Only check connection if socket is initialized
      if (SocketService.instance.status != SocketStatus.idle) {
        final newConnectionStatus = socketRepo.isConnected;
        
        // If we just got connected, show the animation
        if (newConnectionStatus && !_isConnected) {
          setState(() {
            _showAnimation = true;
            _animationController.reset();
            _animationController.forward();
          });
        }
        
        // Update connection status
        if (newConnectionStatus != _isConnected) {
          setState(() {
            _isConnected = newConnectionStatus;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _connectionCheckTimer.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final socketRepo = getIt<GroupSocketRepo>();
    
    // If socket is not initialized, don't show anything
    if (SocketService.instance.status == SocketStatus.idle) {
      return const SizedBox.shrink();
    }
    
    final isConnected = socketRepo.isConnected;
    
    // Show connection success animation
    if (_showAnimation) {
      return AnimatedBuilder(
        animation: _opacityAnimation,
        builder: (context, child) {
          return Opacity(
            opacity: _opacityAnimation.value,
            child: Padding(
              padding: EdgeInsets.only(left: 1.w),
              child: const CircleAvatar(
                radius: 14,
                backgroundColor: primaryColor,
                child: Icon(Icons.check, color: Colors.white),
              ),
            ),
          );
        },
      );
    }
    
    // Show disconnected/reconnecting indicator
    if (!isConnected) {
      return InkWell(
        onTap: () {
          AppSnackbars.showSnackBar(
              context,
              "جاري استعادة الاتصال\n الرجاء التأكد من جودة الشبكة",
              primaryColor);
        },
        child: Padding(
          padding: EdgeInsets.only(left: 1.w),
          child: CircleAvatar(
            radius: 14,
            backgroundColor: primaryColor.withOpacity(0.8),
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            ),
          ),
        ),
      );
    }
    
    // Default - no indicator when connected and animation finished
    return const SizedBox.shrink();
  }
}