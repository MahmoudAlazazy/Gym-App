import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../widgets/muscle_map_body.dart';
import '../widgets/muscle_slug_mapper.dart';
import '../widgets/exercise_clip_player.dart';

/// Exercise detail — the shape the client pointed at: a large media area with
/// tap to play and a minimize control, the name underneath, then how to do it.
///
/// The media is a coach upload stored in Supabase storage. Nothing is bundled
/// and no third-party exercise artwork ships with the app: with no path, the
/// area shows a neutral placeholder instead.
class ExerciseDetailScreen extends StatelessWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.name,
    this.mediaUrl,
    this.mediaClipUrl,
    this.bodyPart,
    this.equipment,
    this.instructions = const [],
    this.setsReps,
    this.targetMuscle,
    this.secondaryMuscles = const [],
  });

  final String name;

  /// Signed URL of the coach's still or clip. Null until a coach uploads one.
  final String? mediaUrl;

  /// The catalogue's three-second clip of the movement, served by our API.
  /// When it is there the media area plays it instead of showing a still.
  final String? mediaClipUrl;
  final String? bodyPart;
  final String? equipment;
  final List<String> instructions;
  final String? setsReps;

  /// The catalogue's own muscle words for this exercise ("quads", "glutes").
  /// They drive the body map; anything the diagram does not know is ignored.
  final String? targetMuscle;
  final List<String> secondaryMuscles;

  bool get _hasMedia => mediaUrl != null && mediaUrl!.isNotEmpty;
  bool get _hasClip => mediaClipUrl != null && mediaClipUrl!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _mediaArea(context),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(name,
                      style: AppTypography.title.copyWith(fontSize: 19, letterSpacing: -0.3)),
                ),
                const Icon(Icons.more_horiz, size: 22, color: AppColors.textSecondary),
              ],
            ),
            if (setsReps != null) ...[
              const SizedBox(height: 4),
              Text(setsReps!, style: AppTypography.subtitle.copyWith(fontSize: 13)),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (bodyPart != null) _tag(bodyPart!),
                if (equipment != null) _tag(equipment!),
              ],
            ),
            if (_hasMuscles) ...[
              const SizedBox(height: 22),
              Text(AppLocalizations.of(context).musclesWorked, style: AppTypography.sectionTitle.copyWith(fontSize: 14)),
              const SizedBox(height: 10),
              _muscleViews(context),
            ],
            if (instructions.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(AppLocalizations.of(context).howToDoIt, style: AppTypography.sectionTitle.copyWith(fontSize: 14)),
              const SizedBox(height: 10),
              for (var i = 0; i < instructions.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}',
                          style: AppTypography.label.copyWith(
                              fontSize: 13, color: AppColors.red)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(instructions[i],
                            style: AppTypography.subtitle
                                .copyWith(fontSize: 13.5, height: 1.5)),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Set<String> get _primarySlugs => muscleSlugs([if (targetMuscle != null) targetMuscle!]);
  Set<String> get _secondarySlugs => muscleSlugs(secondaryMuscles);

  bool get _hasMuscles => _primarySlugs.isNotEmpty || _secondarySlugs.isNotEmpty;

  /// Front, and the back too when the exercise works anything on it.
  Widget _muscleViews(BuildContext context) {
    final all = {..._primarySlugs, ..._secondarySlugs};
    final needsBack = all.any(isBackMuscle);
    final views = <Widget>[
      _muscleView('front', AppLocalizations.of(context).front),
      if (needsBack) _muscleView('back', AppLocalizations.of(context).back),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < views.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: views[i]),
        ],
      ],
    );
  }

  Widget _muscleView(String side, String label) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: MuscleMapBody(
              side: side,
              primary: _primarySlugs,
              secondary: _secondarySlugs,
              height: 190,
            ),
          ),
          const SizedBox(height: 4),
          ScriptText(label, style: AppTypography.caption.copyWith(color: AppColors.textDim)),
        ],
      ),
    );
  }

  Widget _mediaArea(BuildContext context) {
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
              Image.network(mediaUrl!, fit: BoxFit.cover)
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
                      const SizedBox(height: 4),
                      Text(AppLocalizations.of(context).coachCanUpload,
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 12, color: AppColors.textDim)),
                    ],
                  ),
                ),
              ),
            if (_hasMedia && !_hasClip)
              const Center(
                child: Icon(Icons.play_circle_fill, size: 58, color: Color(0xE6FFFFFF)),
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

  Widget _pill({required IconData icon, required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xCC1C1C1C),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.hairlineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            ScriptText(label, style: AppTypography.label.copyWith(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(text, style: AppTypography.subtitle.copyWith(fontSize: 12)),
    );
  }
}
