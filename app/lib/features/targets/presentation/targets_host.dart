import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/theme/app_typography.dart';
import '../../../core/ui/widgets/load_states.dart';
import '../../../core/ui/widgets/screen_header.dart';
import '../../auth/domain/entities/app_user.dart';
import '../../auth/domain/usecases/auth_usecases.dart';
import '../../onboarding/domain/entities/goal_profile.dart';
import '../../onboarding/domain/usecases/goal_usecases.dart';
import '../domain/entities/targets_view.dart';
import '../domain/target_calculator.dart';
import '../domain/usecases/target_usecases.dart';
import 'screens/targets_screen.dart';

/// The client's own targets: what he is on, what the app would suggest from his
/// own answers, and the one action he has, which is to send that suggestion to
/// his coach. Nothing here sets a target: only the coach approves one.
class TargetsHost extends StatefulWidget {
  const TargetsHost({
    super.key,
    this.loadUser,
    this.loadGoal,
    this.loadCurrent,
    this.suggest,
    this.accept,
  });

  final LoadCurrentUser? loadUser;
  final LoadGoalProfile? loadGoal;
  final LoadCurrentTarget? loadCurrent;
  final SuggestTargets? suggest;
  final AcceptTargets? accept;

  @override
  State<TargetsHost> createState() => _TargetsHostState();
}

class _TargetsHostState extends State<TargetsHost> {
  AppUser? _user;
  GoalProfile? _goal;
  TargetsView _view = TargetsView.empty;
  bool _busy = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final user = widget.loadUser;
      final goal = widget.loadGoal;
      final current = widget.loadCurrent;
      final results = await Future.wait<Object?>([
        if (user != null) user(),
        if (goal != null) goal(),
        if (current != null) current(''),
      ]);
      var i = 0;
      final loadedUser = user == null ? null : results[i++] as AppUser?;
      final loadedGoal = goal == null ? null : results[i++] as GoalProfile?;
      final loadedView =
          current == null ? TargetsView.empty : results[i++] as TargetsView;
      if (!mounted) return;
      setState(() {
        _user = loadedUser;
        _goal = loadedGoal;
        _view = loadedView;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_busy) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_failed) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 34, 12, 0),
                child: Row(
                  children: [
                    BackChevron(onTap: () => Navigator.of(context).maybePop()),
                    const SizedBox(width: 8),
                    Text(l.targetsTitle,
                        style: AppTypography.screenTitle
                            .copyWith(fontSize: 26, height: 0.95)),
                  ],
                ),
              ),
              Expanded(
                child: LoadErrorState(
                  title: l.loadErrorTitle,
                  message: l.loadErrorBody,
                  retryLabel: l.retry,
                  onRetry: _load,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final answers = _goal?.answers;
    // The server owns the rule: when it has a suggestion for this client, those
    // are the numbers on the screen. The local calculator is only the preview
    // for a build with no backend, where there is nothing to ask.
    final suggestion = _view.suggested ??
        TargetCalculator.suggest(
          weightKg: answers?.weightKg,
          goal: answers?.goal,
          daysPerWeek: answers?.daysPerWeek,
          heightCm: answers?.heightCm,
          age: answers?.age,
        );

    return TargetsScreen(
      clientName: _user?.fullName ?? '',
      suggestion: suggestion,
      current: _view.target,
      readOnly: _view.hasCoach,
      setByName: _view.target?.setByName ?? _view.coachName,
      waitingForCoach: _view.waitingForCoach,
      // The button writes the numbers on the screen, the suggested ones or the
      // ones he moved, and the screen then shows the target he is on.
      onApprove: _view.hasCoach || widget.accept == null
          ? null
          : (kcal, protein, carb, fat) => widget.accept!(
                energyKcal: kcal,
                proteinG: protein,
                carbG: carb,
                fatG: fat,
              ),
    );
  }
}
