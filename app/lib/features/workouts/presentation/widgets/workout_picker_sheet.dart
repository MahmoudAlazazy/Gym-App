import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/usecases/workout_usecases.dart';

/// Picks one of the coach's saved workouts for a day of the program. Rest is an
/// explicit option, not the absence of a choice.
class WorkoutPickerSheet extends StatefulWidget {
  const WorkoutPickerSheet({
    super.key,
    this.workouts = const [],
    this.loadMyWorkouts,
  });

  final List<({String id, String title, int exerciseCount})> workouts;

  /// When set, the sheet loads the coach's workouts instead of using [workouts].
  final LoadMyWorkouts? loadMyWorkouts;

  @override
  State<WorkoutPickerSheet> createState() => _WorkoutPickerSheetState();
}

class _WorkoutPickerSheetState extends State<WorkoutPickerSheet> {
  late List<({String id, String title, int exerciseCount})> _items = [
    ...widget.workouts
  ];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final useCase = widget.loadMyWorkouts;
    if (useCase != null) {
      _loading = true;
      useCase().then((result) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          result.fold(
              (rows) => _items = rows, (error) => _error = error.message);
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(context).pickWorkout,
                style: AppTypography.title.copyWith(fontSize: 17)),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: AppColors.surfaceDeep,
                    color: AppColors.red),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(AppLocalizations.of(context).workoutsError,
                    style: AppTypography.subtitle.copyWith(fontSize: 13)),
              ),
            for (final w in _items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: ScriptText(w.title,
                    style: AppTypography.label.copyWith(fontSize: 14)),
                subtitle: Text(
                    AppLocalizations.of(context).exerciseCount(w.exerciseCount),
                    style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
                onTap: () =>
                    Navigator.of(context).pop((id: w.id, label: w.title)),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.hotel,
                  size: 18, color: AppColors.textSecondary),
              title: Text(AppLocalizations.of(context).restDay,
                  style: AppTypography.label.copyWith(fontSize: 14)),
              onTap: () => Navigator.of(context)
                  .pop((id: null, label: AppLocalizations.of(context).restDay)),
            ),
          ],
        ),
      ),
    );
  }
}
