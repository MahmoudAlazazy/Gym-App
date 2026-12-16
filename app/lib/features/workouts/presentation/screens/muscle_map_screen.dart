import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../widgets/muscle_map_body.dart';
import '../widgets/muscle_slug_mapper.dart';

/// Which muscles an exercise trains. The diagram is path data from MuscleMap
/// (MIT, Melih Colpan), highlighted from the exercise's own muscle names, so
/// there is no per-exercise artwork.
class MuscleMapScreen extends StatefulWidget {
  const MuscleMapScreen({
    super.key,
    required this.exerciseName,
    required this.targetMuscle,
    this.secondaryMuscles = const [],
  });

  final String exerciseName;
  final String targetMuscle;
  final List<String> secondaryMuscles;

  @override
  State<MuscleMapScreen> createState() => _MuscleMapScreenState();
}

class _MuscleMapScreenState extends State<MuscleMapScreen> {
  late final Set<String> _primary = muscleSlugs([widget.targetMuscle]);
  late final Set<String> _secondary = muscleSlugs(widget.secondaryMuscles);
  late String _side =
      _primary.any(isBackMuscle) && !_primary.any((s) => !isBackMuscle(s))
          ? 'back'
          : 'front';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.arrow_back,
                        size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ScriptText(widget.exerciseName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(fontSize: 18)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _sideChip(AppLocalizations.of(context).muscleFront, 'front'),
                  const SizedBox(width: 8),
                  _sideChip(AppLocalizations.of(context).muscleBack, 'back'),
                  const Spacer(),
                  _legendDot(AppColors.red,
                      AppLocalizations.of(context).musclePrimary),
                  const SizedBox(width: 10),
                  _legendDot(AppColors.red.withOpacity(0.38),
                      AppLocalizations.of(context).muscleSecondary),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: MuscleMapBody(
                  side: _side,
                  primary: _primary,
                  secondary: _secondary,
                  height: 560,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context).targetMuscle,
                        style: AppTypography.subtitle
                            .copyWith(fontSize: 10.5, letterSpacing: 1.1)),
                    const SizedBox(height: 4),
                    Text(widget.targetMuscle,
                        style: AppTypography.label.copyWith(fontSize: 14)),
                    if (widget.secondaryMuscles.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(AppLocalizations.of(context).alsoWorked,
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 10.5, letterSpacing: 1.1)),
                      const SizedBox(height: 4),
                      Text(widget.secondaryMuscles.join(', '),
                          style: AppTypography.label.copyWith(
                              fontSize: 13, color: AppColors.textSecondary)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideChip(String label, String side) {
    final active = _side == side;
    return GestureDetector(
      onTap: () => setState(() => _side = side),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.wine : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: active ? AppColors.red : AppColors.hairlineStrong),
        ),
        child: Text(label,
            style: AppTypography.label.copyWith(
                fontSize: 12.5, color: active ? AppColors.red : Colors.white)),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: AppTypography.subtitle.copyWith(fontSize: 11)),
      ],
    );
  }
}
