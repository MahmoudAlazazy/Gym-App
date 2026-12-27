import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import 'muscle_map_body.dart';
import 'muscle_slug_mapper.dart';

/// The exercise's muscles, front and (only when it works them) back, each on
/// its own body map.
class ExerciseMuscleViews extends StatelessWidget {
  const ExerciseMuscleViews({
    super.key,
    required this.targetMuscle,
    required this.secondaryMuscles,
  });

  final String? targetMuscle;
  final List<String> secondaryMuscles;

  Set<String> get _primary =>
      muscleSlugs([if (targetMuscle != null) targetMuscle!]);

  Set<String> get _secondary => muscleSlugs(secondaryMuscles);

  /// Front, and the back too when the exercise works anything on it.
  Widget build(BuildContext context) {
    final all = {..._primary, ..._secondary};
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
              primary: _primary,
              secondary: _secondary,
              height: 190,
            ),
          ),
          const SizedBox(height: 4),
          ScriptText(label,
              style: AppTypography.caption.copyWith(color: AppColors.textDim)),
        ],
      ),
    );
  }
}
