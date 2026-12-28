import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/remote_photo.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/ui/theme/app_colors.dart';

/// The catalogue's clip of a movement, playing on a loop.
///
/// The clips are three seconds, silent, and small, so they play themselves
/// rather than waiting for a tap: the point of the exercise page is to show
/// the movement. Until the first frame is ready the poster still holds the
/// space, and if the clip cannot load the poster stays and the page says
/// nothing it cannot back up.
class ExerciseClipPlayer extends StatefulWidget {
  const ExerciseClipPlayer({super.key, required this.url, this.posterUrl});

  final String url;
  final String? posterUrl;

  @override
  State<ExerciseClipPlayer> createState() => _ExerciseClipPlayerState();
}

class _ExerciseClipPlayerState extends State<ExerciseClipPlayer> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      // Half speed: the clients said the movement played too fast to follow.
      // One number, so a different pace is a different number, not a new clip.
      await controller.setPlaybackSpeed(0.5);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      await controller.play();
      setState(() {});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready =
        controller != null && controller.value.isInitialized && !_failed;
    if (!ready) {
      final poster = widget.posterUrl;
      if (poster != null) {
        return RemotePhoto(
          poster,
          fit: BoxFit.cover,
          errorWidget: const ColoredBox(color: AppColors.surface),
        );
      }
      return const ColoredBox(
        color: AppColors.surface,
        child: Center(
          child: Icon(Icons.fitness_center_rounded,
              size: 30, color: AppColors.textDim),
        ),
      );
    }
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: controller.value.size.width,
        height: controller.value.size.height,
        child: VideoPlayer(controller),
      ),
    );
  }
}
