import 'package:flutter/material.dart';
import 'package:better_player_plus/better_player_plus.dart';

class CustomVideoPlayer extends StatefulWidget {
  final String url;
  final VoidCallback onVideoEnd;

  const CustomVideoPlayer({
    super.key,
    required this.url,
    required this.onVideoEnd,
  });

  @override
  State<CustomVideoPlayer> createState() => _CustomVideoPlayerState();
}

class _CustomVideoPlayerState extends State<CustomVideoPlayer> {
  BetterPlayerController? _controller;

  @override
  void initState() {
    super.initState();

    BetterPlayerDataSource dataSource = BetterPlayerDataSource(
      BetterPlayerDataSourceType.network,
      widget.url,
      cacheConfiguration: const BetterPlayerCacheConfiguration(
        useCache: true,
        preCacheSize: 5 * 1024 * 1024, // 5 MB
        maxCacheSize: 50 * 1024 * 1024, // 50 MB
        maxCacheFileSize: 10 * 1024 * 1024, // 10 MB
      ),
    );

    _controller = BetterPlayerController(
      const BetterPlayerConfiguration(
        autoPlay: true,
        looping: false,
        fit: BoxFit.cover, // cover whole container
        aspectRatio: 9 / 16, // force same as images
        expandToFill: true,
        controlsConfiguration: BetterPlayerControlsConfiguration(
          showControls: false,
        ),
      ),
      betterPlayerDataSource: dataSource,
    );

    _controller?.addEventsListener((event) {
      if (event.betterPlayerEventType == BetterPlayerEventType.finished) {
        widget.onVideoEnd(); // Notify parent when video ends
      }
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BetterPlayer(controller: _controller!);
  }
}
