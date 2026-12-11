import 'dart:async';

// import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:just_audio/just_audio.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/cubits/group_cubit.dart';
import 'package:tarouq/core/database/models/user_model.dart';
import 'package:just_audio_cache/just_audio_cache.dart';

class FlashMessagesWidget extends StatefulWidget {
  const FlashMessagesWidget({super.key});

  @override
  State<FlashMessagesWidget> createState() => _FlashMessagesWidgetState();
}

class _FlashMessagesWidgetState extends State<FlashMessagesWidget>
    with TickerProviderStateMixin {
  final List<AnimationController> _controllers = [];
  final List<Flash> _activeFlashes = [];
  StreamSubscription<Flash>? _flashSubscription;
  AudioPlayer? _audioPlayer;
  bool _isShowingMessage = false;
  GroupCubit? _cubit;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _listenToFlashes();
  }

  void _listenToFlashes() {
    _cubit = context.read<GroupCubit>();
    _flashSubscription = _cubit!.flashStream?.listen(_showFloatingMessage);
    _cubit!.micOpened.addListener(_hush);
  }

  /// This phone started recording: a flash voice still playing stops, so
  /// it doesn't end up in the verse or the موال. Its pill stays.
  void _hush() {
    if (_audioPlayer?.playing ?? false) {
      debugPrint('⚡ [Flash] mic opened: flash voice stopped');
    }
    _audioPlayer?.stop();
  }

  @override
  void dispose() {
    _cubit?.micOpened.removeListener(_hush);
    _flashSubscription?.cancel();
    _audioPlayer?.dispose();
    _audioPlayer = null;
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _showFloatingMessage(Flash flash) async {
    // Wait if another message is being shown
    while (_isShowingMessage) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    if (!mounted) return;
    _isShowingMessage = true;

    final controller =
        AnimationController(duration: const Duration(seconds: 3), vsync: this);

    // Shown but silent while this phone records (a verse or a موال): the
    // mic would take the sound in.
    final silent = context.read<GroupCubit>().micOpen;
    debugPrint('⚡ [Flash] ${flash.name}: ${silent ? 'silent (mic open)' : 'plays'}');
    controller.addStatusListener((status) async {
      if (status == AnimationStatus.forward) {
        if (flash.filePath.isNotEmpty && !silent) {
          try {
            await _audioPlayer?.stop();
            _audioPlayer ??= AudioPlayer();
            if (flash.filePath.startsWith('http')) {
              await _audioPlayer?.dynamicSet(url: flash.filePath);
            } else {
              await _audioPlayer?.setAsset(flash.filePath);
            }
            await _audioPlayer?.play();
          } catch (e) {
            debugPrint('Error playing audio: $e');
            _audioPlayer?.dispose();
            _audioPlayer = AudioPlayer();
          }
        }
      } 
      // else if (status == AnimationStatus.completed) {
      //   await _audioPlayer?.stop();
      // }
    });

    setState(() {
      _controllers.add(controller);
      _activeFlashes.add(flash);
    });

    await controller.forward();

    if (!mounted) return;

    setState(() {
      final index = _controllers.indexOf(controller);
      if (index != -1) {
        _controllers.removeAt(index);
        _activeFlashes.removeAt(index);
      }
      controller.dispose();
      _isShowingMessage = false;
    });
  }

  Widget _buildMessageWidget(int index) {
    if (index >= _controllers.length || index >= _activeFlashes.length) {
      return const SizedBox();
    }

    // Centred, between the seats on the left and the comments on the
    // right: a gold pill with the flash's name while its sound plays (the
    // comments keep its line, "أرسل ⚡ …").
    return Positioned(
      left: 0,
      right: 0,
      bottom: 50,
      child: Center(
        child: FadeTransition(
          opacity: Tween(begin: 1.0, end: 0.0).animate(CurvedAnimation(
              parent: _controllers[index], curve: const Interval(0.6, 1.0))),
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.8),
              end: Offset.zero,
            ).animate(CurvedAnimation(
                parent: _controllers[index],
                curve: const Interval(0, 0.25, curve: Curves.easeOutBack))),
            child: Container(
              constraints: BoxConstraints(maxWidth: 60.w),
              padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 14, 7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xffFFE29A), Color(0xffD9A93F)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xffD9A93F).withOpacity(0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bolt_rounded,
                      size: 20, color: Color(0xff3A2A06)),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      _activeFlashes[index].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0,
                          color: const Color(0xff3A2A06)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.graphic_eq_rounded,
                      size: 18, color: Color(0xff3A2A06)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: SizedBox(
        height: 50.h,
        width: 100.w,
        child: Stack(
          children: [
            for (var i = 0; i < _activeFlashes.length; i++)
              _buildMessageWidget(i),
          ],
        ),
      ),
    );
  }
}
