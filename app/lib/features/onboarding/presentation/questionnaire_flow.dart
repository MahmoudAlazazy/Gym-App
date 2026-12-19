import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/theme/app_typography.dart';
import 'goal_profile_controller.dart';
import 'screens/days_screen.dart';
import 'screens/goal_screen.dart';
import 'screens/injuries_screen.dart';
import 'screens/place_screen.dart';

/// The four steps as one flow.
///
/// One controller for the whole flow on purpose: every step carries what came
/// before, so the last step holds the complete set of answers. When the flow is
/// a registration, [onFinish] creates the account and stores the answers in one
/// move, and nothing reaches the server before that: a client who stops at step
/// two leaves no user behind.
class QuestionnaireFlow extends StatefulWidget {
  const QuestionnaireFlow({
    super.key,
    this.controller,
    this.onDone,
    this.onFinish,
    this.onEditCredentials,
  });

  final GoalProfileController? controller;

  /// Called when the last step is saved. The flow does not know where the app
  /// goes next; the route does.
  final VoidCallback? onDone;

  /// Creates the account and stores the answers. Returns the sentence to show
  /// when it did not work, or null when it did. Without it the flow only keeps
  /// the answers locally, which is what an existing client editing them wants.
  final Future<String?> Function()? onFinish;

  /// Offered next to a failure the person can fix by changing the address.
  final VoidCallback? onEditCredentials;

  @override
  State<QuestionnaireFlow> createState() => _QuestionnaireFlowState();
}

class _QuestionnaireFlowState extends State<QuestionnaireFlow> {
  int _step = 0;
  bool _submitting = false;
  String? _problem;

  void _next() => setState(() => _step = (_step + 1).clamp(0, 3));

  Future<void> _finish() async {
    final finish = widget.onFinish;
    if (finish == null) {
      widget.onDone?.call();
      return;
    }
    setState(() {
      _submitting = true;
      _problem = null;
    });
    final problem = await finish();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _problem = problem;
    });
    if (problem == null) widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final step = switch (_step) {
      0 => GoalScreen(controller: controller, onNext: _next),
      1 => DaysScreen(controller: controller, onNext: _next),
      2 => PlaceScreen(controller: controller, onNext: _next),
      _ => InjuriesScreen(controller: controller, onFinish: _finish),
    };
    if (!_submitting && _problem == null) return step;
    return Stack(
      children: [
        step,
        if (_problem != null)
          Positioned(
            left: 16,
            right: 16,
            top: MediaQuery.of(context).padding.top + 8,
            child: _ProblemBanner(
                problem: _problem!, onEdit: widget.onEditCredentials),
          ),
        if (_submitting)
          const Positioned.fill(
            child: ColoredBox(
              color: Color(0xCC000000),
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.red)),
            ),
          ),
      ],
    );
  }
}

/// What went wrong at the very end, where the person can still act on it.
class _ProblemBanner extends StatelessWidget {
  const _ProblemBanner({required this.problem, this.onEdit});

  final String problem;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.red.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(problem,
              style: AppTypography.caption
                  .copyWith(fontSize: 12.5, color: AppColors.red)),
          if (onEdit != null) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: onEdit,
              child: Text(
                t.changeTheEmail,
                style: AppTypography.caption.copyWith(
                    fontSize: 12.5,
                    color: AppColors.gold,
                    decoration: TextDecoration.underline),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
