import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../onboarding/domain/entities/goal_profile.dart';
import '../../domain/entities/nutrition_target.dart';
import '../../domain/entities/target_suggestion.dart';

/// The coach's side of the targets flow: what the app suggested, why, and the
/// decision. Nothing here is a target until he approves it.
class TargetsScreen extends StatefulWidget {
  const TargetsScreen({
    super.key,
    required this.clientName,
    required this.suggestion,
    this.current,
    this.readOnly = false,
    this.setByName,
    this.waitingForCoach = false,
    this.onApprove,
  });

  final String clientName;
  final TargetSuggestion suggestion;

  /// The target the client is on now, when there is one.
  final NutritionTarget? current;

  /// True when a coach sets the numbers: the client reads them and changes
  /// nothing, so there are no steppers and no action.
  final bool readOnly;

  /// Who set the numbers, when the server says.
  final String? setByName;

  /// With a coach and no target from him yet.
  final bool waitingForCoach;

  /// Null means demo: approving does nothing and the screen says so.
  final Future<NutritionTarget> Function(
      int kcal, int protein, int carb, int fat)? onApprove;

  @override
  State<TargetsScreen> createState() => _TargetsScreenState();
}

class _TargetsScreenState extends State<TargetsScreen> {
  late int _kcal = widget.suggestion.energyKcal;
  late int _protein = widget.suggestion.proteinG;
  late int _carb = widget.suggestion.carbG;
  late int _fat = widget.suggestion.fatG;
  bool _saving = false;
  String? _error;
  NutritionTarget? _approved;

  bool get _changed =>
      _kcal != widget.suggestion.energyKcal ||
      _protein != widget.suggestion.proteinG ||
      _carb != widget.suggestion.carbG ||
      _fat != widget.suggestion.fatG;

  Future<void> _approve() async {
    final approve = widget.onApprove;
    if (approve == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await approve(_kcal, _protein, _carb, _fat);
      if (!mounted) return;
      setState(() => _approved = saved);
    } catch (e) {
      if (!mounted) return;
      setState(
          () => _error = AppLocalizations.of(context).targetsNotApproved('$e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inputs = widget.suggestion.inputs;
    final active = _approved ?? widget.current;
    // Nothing to accept when the numbers on screen are the target he is on.
    final pending = active == null ||
        active.energyKcal != _kcal ||
        active.proteinG != _protein ||
        active.carbG != _carb ||
        active.fatG != _fat;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 34, 12, 0),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppLocalizations.of(context).targetsTitle,
                            style: AppTypography.screenTitle
                                .copyWith(fontSize: 26, height: 0.95)),
                        const SizedBox(height: 4),
                        Text(widget.clientName,
                            style: AppTypography.subtitle
                                .copyWith(fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
                children: [
                  if (active != null) _activeCard(active),
                  if (widget.waitingForCoach)
                    _card(
                      title: AppLocalizations.of(context).currentTargetTitle,
                      child: Text(
                        AppLocalizations.of(context).targetsWaitingForCoach,
                        style: AppTypography.subtitle
                            .copyWith(fontSize: 13, height: 1.4),
                      ),
                    ),
                  _card(
                    title: AppLocalizations.of(context).whySuggested,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _input(
                            AppLocalizations.of(context).targetsWeight,
                            inputs.usedFallbackWeight
                                ? AppLocalizations.of(context)
                                    .targetsWeightFallback(
                                        inputs.weightKg.round())
                                : AppLocalizations.of(context).targetsWeightKg(
                                    '${inputs.weightKg.round()}')),
                        _input(
                            AppLocalizations.of(context).targetsGoal,
                            _goalLabel(
                                inputs.goal, AppLocalizations.of(context))),
                        _input(
                            AppLocalizations.of(context).targetsTrainingDays,
                            inputs.daysPerWeek == null
                                ? AppLocalizations.of(context).notAnswered
                                : AppLocalizations.of(context)
                                    .targetsDaysAWeek(inputs.daysPerWeek!)),
                        const SizedBox(height: 6),
                        Text(
                          AppLocalizations.of(context).targetsWhyBody,
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 12, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  // With a coach the numbers are his, so the app's own numbers
                  // have no business standing next to them.
                  if (!widget.readOnly) ...[
                    const SizedBox(height: 12),
                    _card(
                      title: _changed
                          ? AppLocalizations.of(context).targetsChanged
                          : AppLocalizations.of(context).targetsSuggestion,
                      child: Column(
                        children: [
                          if (widget.readOnly) ...[
                            _input(AppLocalizations.of(context).targetsCalories,
                                '$_kcal'),
                            _input(AppLocalizations.of(context).targetsProtein,
                                '$_protein'),
                            _input(AppLocalizations.of(context).targetsCarbs,
                                '$_carb'),
                            _input(AppLocalizations.of(context).targetsFat,
                                '$_fat'),
                          ] else ...[
                            _numberField(
                                AppLocalizations.of(context).targetsCalories,
                                _kcal,
                                (v) => setState(() => _kcal = v)),
                            _numberField(
                                AppLocalizations.of(context).targetsProtein,
                                _protein,
                                (v) => setState(() => _protein = v)),
                            _numberField(
                                AppLocalizations.of(context).targetsCarbs,
                                _carb,
                                (v) => setState(() => _carb = v)),
                            _numberField(
                                AppLocalizations.of(context).targetsFat,
                                _fat,
                                (v) => setState(() => _fat = v)),
                          ],
                        ],
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!,
                        style: AppTypography.caption
                            .copyWith(fontSize: 12, color: AppColors.red)),
                  ],
                ],
              ),
            ),
            if (!widget.readOnly)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: ElevatedButton(
                    // No action wired means nothing to press: a button that
                    // only reports its own absence is not a button.
                    onPressed: _saving || widget.onApprove == null || !pending
                        ? null
                        : _approve,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      disabledBackgroundColor: AppColors.surfaceRaised,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      _saving
                          ? AppLocalizations.of(context).targetsApproving
                          : active == null
                              ? AppLocalizations.of(context).targetsApprove
                              : AppLocalizations.of(context).targetsApproveNew,
                      style: AppTypography.label
                          .copyWith(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _activeCard(NutritionTarget target) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x33E6171F)),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF7A1216), Color(0xFF3A0C0E), Color(0xFF141414)],
            stops: [0, 0.55, 1],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(context).currentTargetTitle,
                style: AppTypography.label.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    color: AppColors.textMuted)),
            const SizedBox(height: 8),
            // One line, in the language's own units: Latin letters and slashes
            // inside an Arabic sentence come out in the wrong order.
            Text(
              AppLocalizations.of(context).targetsMacroLine(target.energyKcal,
                  target.proteinG, target.carbG, target.fatG),
              style: AppTypography.title.copyWith(fontSize: 15, height: 1.3),
            ),
            if (widget.setByName != null) ...[
              const SizedBox(height: 4),
              Text(
                AppLocalizations.of(context).targetsSetBy(widget.setByName!),
                style: AppTypography.caption
                    .copyWith(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      );

  Widget _card({required String title, required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: AppTypography.label.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    color: AppColors.textDim)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _input(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            SizedBox(
              width: 118,
              child: Text(label,
                  style: AppTypography.subtitle.copyWith(fontSize: 12)),
            ),
            Expanded(
              child: Text(value,
                  style: AppTypography.label
                      .copyWith(fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

  Widget _numberField(String label, int value, ValueChanged<int> onChanged) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: AppTypography.subtitle.copyWith(fontSize: 12)),
            ),
            const Spacer(),
            _stepper(
                Icons.remove, () => onChanged((value - 10).clamp(0, 10000))),
            SizedBox(
              width: 62,
              child: Text('$value',
                  textAlign: TextAlign.center,
                  style: AppTypography.title.copyWith(fontSize: 15)),
            ),
            _stepper(Icons.add, () => onChanged((value + 10).clamp(0, 10000))),
          ],
        ),
      );

  Widget _stepper(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
      );

  static String _goalLabel(FitnessGoal? goal, AppLocalizations l) =>
      switch (goal) {
        null => l.notAnswered,
        FitnessGoal.loseWeight => l.goalLoseWeightLower,
        FitnessGoal.buildMuscle => l.goalBuildMuscleLower,
        FitnessGoal.getInShape => l.goalGetInShape,
        FitnessGoal.generalFitness => l.goalGeneralFitness,
      };
}
