import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/form_check_clip.dart';
import '../coach_clips_controller.dart';

/// The clips one client sent, newest first, on his detail screen.
///
/// A clip plays from a short-lived signed link because the bucket is private.
/// When the file is gone the row says so and stays in the list: the row is the
/// record that he sent it, and dropping it would hide that.
class CoachClipsCard extends StatefulWidget {
  const CoachClipsCard({super.key, required this.clientId, this.controller});

  final String clientId;

  /// Null means this build has no backend: the card says so rather than
  /// pretending the client sent nothing.
  final CoachClipsController? controller;

  @override
  State<CoachClipsCard> createState() => _CoachClipsCardState();
}

class _CoachClipsCardState extends State<CoachClipsCard> {
  String? _opening;

  @override
  void initState() {
    super.initState();
    widget.controller?.loadFor(widget.clientId);
  }

  Future<void> _play(CoachClip clip) async {
    final controller = widget.controller;
    if (controller == null) return;
    setState(() => _opening = clip.id);
    try {
      final url = await controller.open(clip);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => _ClipPlayerDialog(url: url, title: clip.exerciseName),
      );
    } catch (_) {
      // The row itself carries the reason, through playbackFailurePath.
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    final clips = controller?.clips ?? const <CoachClip>[];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.formCheckClipsTitle,
              style: AppTypography.label
                  .copyWith(fontSize: 12.5, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          if (controller == null)
            Text(l.formCheckNoBackend,
                style: AppTypography.subtitle.copyWith(
                    fontSize: 12.5, height: 1.45, color: AppColors.textDim))
          else if (clips.isEmpty)
            Text(l.formCheckNoClips,
                style: AppTypography.subtitle.copyWith(
                    fontSize: 12.5, height: 1.45, color: AppColors.textDim))
          else
            for (final clip in clips) _row(clip, l, controller),
        ],
      ),
    );
  }

  Widget _row(
      CoachClip clip, AppLocalizations l, CoachClipsController controller) {
    final missing = controller.playbackFailurePath == clip.storagePath;
    final opening = _opening == clip.id;
    final parts = <String>[
      _date(clip.recordedAt),
      if (clip.durationSeconds != null) '${clip.durationSeconds}s',
      clip.watched ? l.formCheckWatched : l.formCheckUnwatched,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: InkWell(
        onTap: missing || opening ? null : () => _play(clip),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: opening
                    ? const CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.red)
                    : Icon(
                        missing
                            ? Icons.error_outline
                            : Icons.play_circle_outline,
                        size: 22,
                        color: missing ? AppColors.red : Colors.white,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ScriptText(clip.exerciseName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(fontSize: 13.5)),
                    const SizedBox(height: 2),
                    Text(
                      missing ? l.formCheckFileGone : parts.join(' · '),
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5,
                          color: missing ? AppColors.red : AppColors.textDim),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// The player itself: a signed link, the clip, and nothing else.
class _ClipPlayerDialog extends StatefulWidget {
  const _ClipPlayerDialog({required this.url, required this.title});

  final String url;
  final String title;

  @override
  State<_ClipPlayerDialog> createState() => _ClipPlayerDialogState();
}

class _ClipPlayerDialogState extends State<_ClipPlayerDialog> {
  late final VideoPlayerController _player =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));

  @override
  void initState() {
    super.initState();
    _player.initialize().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _player.value.isInitialized;
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScriptText(widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(fontSize: 14)),
            const SizedBox(height: 10),
            if (!ready)
              const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()))
            else
              AspectRatio(
                aspectRatio: _player.value.aspectRatio,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    VideoPlayer(_player),
                    GestureDetector(
                      onTap: () => setState(() {
                        _player.value.isPlaying
                            ? _player.pause()
                            : _player.play();
                      }),
                      child: Icon(
                        _player.value.isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_fill,
                        size: 46,
                        color: const Color(0xCCFFFFFF),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context).closeWord,
                  style: AppTypography.label.copyWith(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
