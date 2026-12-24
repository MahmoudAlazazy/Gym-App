import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import 'exercise_detail_parts.dart';
import 'exercise_media_panel.dart';
import 'exercise_muscle_views.dart';
import 'muscle_slug_mapper.dart';
import 'session_exercise_card.dart';

/// Everything inside the exercise page's list: the video, then either the live
/// session card or the movement's name, then the tags, the muscles and the
/// coach's instructions.
///
/// It was the body of the screen's build. The screen still owns the writing;
/// this lays it out.
class ExerciseDetailBody extends StatelessWidget {
  const ExerciseDetailBody({
    super.key,
    required this.l,
    required this.mediaUrl,
    required this.mediaClipUrl,
    required this.exercise,
    required this.name,
    required this.setsReps,
    required this.bodyPart,
    required this.equipment,
    required this.targetMuscle,
    required this.secondaryMuscles,
    required this.instructions,
    required this.inSession,
    required this.onSetTapped,
    required this.onSkipTapped,
    required this.onWeightChanged,
  });

  final AppLocalizations l;
  final String? mediaUrl;
  final String? mediaClipUrl;

  /// Null on the reference page: the movement is not part of a session.
  final LoggedExercise? exercise;

  final String name;
  final String? setsReps;
  final String? bodyPart;
  final String? equipment;
  final String? targetMuscle;
  final List<String> secondaryMuscles;
  final List<String> instructions;
  final bool inSession;

  final void Function(SetEntry entry) onSetTapped;
  final VoidCallback onSkipTapped;
  final void Function(SetEntry entry, double? weight) onWeightChanged;

  bool get _hasMuscles =>
      muscleSlugs([if (targetMuscle != null) targetMuscle!]).isNotEmpty ||
      muscleSlugs(secondaryMuscles).isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final card = exercise;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        ExerciseMediaPanel(mediaUrl: mediaUrl, mediaClipUrl: mediaClipUrl),
        const SizedBox(height: 16),
        if (card != null)
          // The session card, the same widget the live session draws.
          SessionExerciseCard(
            exercise: card,
            onSetTapped: onSetTapped,
            onSkipTapped: onSkipTapped,
            onWeightChanged: onWeightChanged,
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: Text(name,
                    style: AppTypography.title
                        .copyWith(fontSize: 19, letterSpacing: -0.3)),
              ),
              const Icon(Icons.more_horiz,
                  size: 22, color: AppColors.textSecondary),
            ],
          ),
          if (setsReps != null) ...[
            const SizedBox(height: 4),
            Text(setsReps!,
                style: AppTypography.subtitle.copyWith(fontSize: 13)),
          ],
        ],
        // In a session the card above already names the movement and what the
        // coach set, which is the shape the client approved; the body-part and
        // equipment tags belong to the catalogue.
        if (!inSession) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (bodyPart != null) ExerciseTag(bodyPart!),
              if (equipment != null) ExerciseTag(equipment!),
            ],
          ),
        ],
        if (_hasMuscles) ...[
          const SizedBox(height: 22),
          Text(l.musclesWorked,
              style: AppTypography.sectionTitle.copyWith(fontSize: 14)),
          const SizedBox(height: 10),
          ExerciseMuscleViews(
            targetMuscle: targetMuscle,
            secondaryMuscles: secondaryMuscles,
          ),
        ],
        if (instructions.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(l.howToDoIt,
              style: AppTypography.sectionTitle.copyWith(fontSize: 14)),
          const SizedBox(height: 10),
          for (var i = 0; i < instructions.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}',
                      style: AppTypography.label
                          .copyWith(fontSize: 13, color: AppColors.red)),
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
    );
  }
}
