import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/remote_photo.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import 'exercise_clip_player.dart';

/// The exercise's picture or clip, with the play mark over a still and the
/// Minimize pill in the corner. It decides what to draw from the two addresses
/// it is given and nothing else.
class ExerciseMediaPanel extends StatelessWidget {
  const ExerciseMediaPanel({
    super.key,
    required this.mediaUrl,
    required this.mediaClipUrl,
  });

  final String? mediaUrl;
  final String? mediaClipUrl;

  bool get _hasMedia => mediaUrl != null && mediaUrl!.isNotEmpty;

  bool get _hasClip => mediaClipUrl != null && mediaClipUrl!.isNotEmpty;

  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_hasClip)
              ExerciseClipPlayer(
                url: mediaClipUrl!,
                posterUrl: _hasMedia ? mediaUrl : null,
              )
            else if (_hasMedia)
              RemotePhoto(mediaUrl!, fit: BoxFit.cover)
            else
              ColoredBox(
                color: AppColors.surface,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.videocam_off_outlined,
                          size: 34, color: AppColors.textDim),
                      const SizedBox(height: 10),
                      Text(AppLocalizations.of(context).noDemoYet,
                          style: AppTypography.subtitle.copyWith(fontSize: 13)),
                    ],
                  ),
                ),
              ),
            if (_hasMedia && !_hasClip)
              const Center(
                child: Icon(Icons.play_circle_fill,
                    size: 58, color: Color(0xE6FFFFFF)),
              ),
            Positioned(
              left: 12,
              bottom: 12,
              child: _pill(
                icon: Icons.close_fullscreen,
                label: AppLocalizations.of(context).minimize,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(
      {required IconData icon,
      required String label,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xCC000000),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.hairlineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            ScriptText(label,
                style: AppTypography.label.copyWith(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
