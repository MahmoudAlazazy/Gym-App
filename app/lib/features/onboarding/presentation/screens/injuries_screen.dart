import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/goal_profile.dart';
import '../goal_profile_controller.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "Any Injuries or Preferred Time?" — step 5. The parent message described
/// this screen's two optional rows but no reference image came with it, so the
/// layout below is mine, drawn in his language.
class InjuriesScreen extends StatefulWidget {
  const InjuriesScreen({super.key, this.controller, this.onFinish});

  final GoalProfileController? controller;

  /// Called once the answers are saved as complete. Both rows are optional, so
  /// this is reachable without typing anything - which is what "optional" means.
  final VoidCallback? onFinish;

  @override
  State<InjuriesScreen> createState() => _InjuriesScreenState();
}

class _InjuriesScreenState extends State<InjuriesScreen> {
  final _injuries = TextEditingController();
  final _time = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final answers = widget.controller?.answers;
    if (answers?.injuries != null) _injuries.text = answers!.injuries!;
    if (answers?.preferredTime != null) _time.text = answers!.preferredTime!;
  }

  @override
  void dispose() {
    _injuries.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    final controller = widget.controller;
    if (controller != null) {
      final ok = await controller.saveStep(GoalAnswers(
        injuries: _injuries.text.trim().isEmpty ? null : _injuries.text.trim(),
        preferredTime: _time.text.trim().isEmpty ? null : _time.text.trim(),
        complete: true,
      ));
      if (!mounted) return;
      setState(() => _saving = false);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).saveFailed)),
        );
        return;
      }
    } else {
      setState(() => _saving = false);
    }
    widget.onFinish?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return QuestionnaireScaffold(
      step: 5,
      title: t.injuriesTitle,
      subtitle: t.injuriesSubtitle,
      actionLabel: _saving ? t.savingWorkout : t.finishWord,
      onAction: _saving ? null : _finish,
      child: Column(
        children: [
          _OptionalRow(
            icon: Icons.health_and_safety_outlined,
            label: t.injuryLabelShort,
            controller: _injuries,
          ),
          const SizedBox(height: 12),
          _OptionalRow(
            icon: Icons.schedule,
            label: t.preferredTime,
            controller: _time,
          ),
        ],
      ),
    );
  }
}

class _OptionalRow extends StatelessWidget {
  const _OptionalRow(
      {required this.icon, required this.label, this.controller});

  final IconData icon;
  final String label;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceDeep,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
                color: AppColors.surfaceCard, shape: BoxShape.circle),
            child: Icon(icon, size: 19, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: controller == null
                ? Text(label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label
                        .copyWith(fontSize: 13.5, height: 1.25))
                : TextField(
                    controller: controller,
                    style: AppTypography.label.copyWith(fontSize: 13.5),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: label,
                      hintStyle: AppTypography.subtitle.copyWith(
                          fontSize: 12.5, color: const Color(0xFF6E6E6E)),
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          Text(AppLocalizations.of(context).optional,
              style: AppTypography.subtitle.copyWith(fontSize: 12)),
          const SizedBox(width: 4),
          const DrillChevron(size: 20, color: AppColors.textDim),
        ],
      ),
    );
  }
}
