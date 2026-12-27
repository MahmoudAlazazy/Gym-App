import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/nutrition_targets.dart';
import '../target_form_cubit.dart';

/// Approving a client's nutrition targets.
///
/// The fields arrive filled in from the numbers already stored, so the usual
/// case is reading them and pressing approve; a coach who disagrees types over
/// them. It returns the numbers the coach confirmed, or null when he closed it.
class TargetSheet extends StatefulWidget {
  const TargetSheet({super.key, required this.title, this.initial});

  final String title;

  /// The suggestion or the current target, whichever the card offered.
  final CoachNutritionTarget? initial;

  static Future<TargetNumbers?> show(
    BuildContext context, {
    required String title,
    CoachNutritionTarget? initial,
  }) {
    return showModalBottomSheet<TargetNumbers>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => TargetSheet(title: title, initial: initial),
    );
  }

  @override
  State<TargetSheet> createState() => _TargetSheetState();
}

class _TargetSheetState extends State<TargetSheet> {
  late final TextEditingController _kcal;
  late final TextEditingController _protein;
  late final TextEditingController _carb;
  late final TextEditingController _fat;
  late final TextEditingController _fibre;
  final TargetFormCubit _form = TargetFormCubit();

  @override
  void initState() {
    super.initState();
    final start = widget.initial;
    final numbers = start == null ? null : TargetNumbers.of(start);
    _kcal = TextEditingController(text: numbers?.energyKcal.toString() ?? '');
    _protein = TextEditingController(text: numbers?.proteinG.toString() ?? '');
    _carb = TextEditingController(text: numbers?.carbG.toString() ?? '');
    _fat = TextEditingController(text: numbers?.fatG.toString() ?? '');
    _fibre = TextEditingController(text: numbers?.fibreG?.toString() ?? '');
  }

  @override
  void dispose() {
    _kcal.dispose();
    _protein.dispose();
    _carb.dispose();
    _fat.dispose();
    _fibre.dispose();
    _form.close();
    super.dispose();
  }

  int? _read(TextEditingController field) => int.tryParse(field.text.trim());

  void _save() {
    final l = AppLocalizations.of(context);
    final kcal = _read(_kcal);
    final protein = _read(_protein);
    final carb = _read(_carb);
    final fat = _read(_fat);
    final fibreText = _fibre.text.trim();
    final fibre = fibreText.isEmpty ? null : int.tryParse(fibreText);

    final problem = _form.problem(
      kcal: kcal,
      protein: protein,
      carb: carb,
      fat: fat,
      fibre: fibre,
    );
    if (problem != null) {
      _form.failed(switch (problem) {
        TargetProblem.missingNumber => l.targetsNumbersRequired,
        TargetProblem.kcalRange => l.targetKcalRange,
        TargetProblem.macroRange => l.targetMacroRange,
      });
      return;
    }
    // The rule above is what makes these four real numbers.
    Navigator.of(context).pop(TargetNumbers(
      energyKcal: kcal!,
      proteinG: protein!,
      carbG: carb!,
      fatG: fat!,
      fibreG: fibre,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TargetFormCubit, TargetFormState>(
      bloc: _form,
      builder: (context, form) => _sheet(context, form),
    );
  }

  Widget _sheet(BuildContext context, TargetFormState form) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.hairlineStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ScriptText(widget.title,
                  style: AppTypography.screenTitleFor(Directionality.of(context)).copyWith(fontSize: 22)),
              const SizedBox(height: 16),
              CoachField(
                key: const ValueKey<String>('target-kcal'),
                label: l.kcalLabel,
                controller: _kcal,
                keyboardType: const TextInputType.numberWithOptions(decimal: false),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: CoachField(
                      key: const ValueKey<String>('target-protein'),
                      label: l.proteinLabel,
                      controller: _protein,
                      keyboardType: const TextInputType.numberWithOptions(decimal: false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CoachField(
                      key: const ValueKey<String>('target-carb'),
                      label: l.carbsLabel,
                      controller: _carb,
                      keyboardType: const TextInputType.numberWithOptions(decimal: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: CoachField(
                      key: const ValueKey<String>('target-fat'),
                      label: l.fatLabel,
                      controller: _fat,
                      keyboardType: const TextInputType.numberWithOptions(decimal: false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CoachField(
                      key: const ValueKey<String>('target-fibre'),
                      label: l.fibreLabel,
                      controller: _fibre,
                      keyboardType: const TextInputType.numberWithOptions(decimal: false),
                    ),
                  ),
                ],
              ),
              if (form.error != null) ...[
                const SizedBox(height: 12),
                ScriptText(form.error!,
                    style: AppTypography.caption.copyWith(fontSize: 11.5, color: AppColors.red)),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                key: const ValueKey<String>('target-save'),
                label: l.targetSave,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
