import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/global/widgets/loading_widget.dart';
import 'package:visibility_detector/visibility_detector.dart';

class ReelsVideoPlayer extends StatefulWidget {
  final String url;

  const ReelsVideoPlayer({super.key, required this.url});

  @override
  _ReelsVideoPlayerState createState() => _ReelsVideoPlayerState();
}

class _ReelsVideoPlayerState extends State<ReelsVideoPlayer> {
  late BetterPlayerController _controller;

  @override
  void initState() {
    super.initState();

    _controller = BetterPlayerController(
      const BetterPlayerConfiguration(
        aspectRatio: 9 / 13,
        autoPlay: true,
        placeholder: Center(
          child: SizedBox(
            height: 40,
            width: 40,
            child: LoadingWidget(),
          ),
        ),
        controlsConfiguration: BetterPlayerControlsConfiguration(
          enableFullscreen: true,
          enableMute: false,
          enablePip: false,
          enableOverflowMenu: false,
          enablePlayPause: false,
          enablePlaybackSpeed: false,
          enableSkips: false,
          enableRetry: false,
          fullscreenEnableIcon: Icons.abc,
          enableAudioTracks: false,
          controlsHideTime: Duration(),
          showControls: false,
        ),
      ),
      betterPlayerDataSource: BetterPlayerDataSource.network(
        widget.url,
        // placeholder: const LoadingWidget(),

        bufferingConfiguration: const BetterPlayerBufferingConfiguration(),

        cacheConfiguration: const BetterPlayerCacheConfiguration(
          maxCacheFileSize: 100 * 1024 * 1024,
          maxCacheSize: 1000 * 1024 * 1024,
          preCacheSize: 100 * 1024 * 1024,
          useCache: true,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
        key: Key(widget.url),
        onVisibilityChanged: (visibilityInfo) {
          var visibilitypercentage = visibilityInfo.visibleFraction * 100;
          if (visibilitypercentage > 50) {
            _controller.play();
          }
        },
        child: BetterPlayer(controller: _controller));
  }
}
