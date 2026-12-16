import 'package:flutter/material.dart';

import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/widgets/load_states.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workouts/domain/repositories/session_repository.dart';
import '../domain/entities/week_plan.dart';
import '../domain/usecases/load_week_plan.dart';
import 'screens/client_plan_screen.dart';

/// The client's plan, from the programme his coach actually sent.
///
/// The screen is read-only: the coach set the week. Every row comes from the
/// server's week plan, so a rest day stays a rest day and a session carries the
/// assignment it opens.
class ClientPlanHost extends StatefulWidget {
  const ClientPlanHost({
    super.key,
    this.loadWeek,
    this.onOpenSession,
    this.clock,
  });

  final LoadWeekPlan? loadWeek;
  final void Function(AssignedSession session)? onOpenSession;
  final DateTime Function()? clock;

  @override
  State<ClientPlanHost> createState() => _ClientPlanHostState();
}

class _ClientPlanHostState extends State<ClientPlanHost> {
  WeekPlan? _plan;
  bool _busy = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final useCase = widget.loadWeek;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final plan = useCase == null
          ? null
          : await useCase(today: (widget.clock ?? DateTime.now)());
      if (!mounted) return;
      setState(() {
        _plan = plan;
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

  /// One row per session the coach put in the week. A day he left empty is not
  /// a session, and a session with no assignment has nothing to open.
  List<AssignedSession> _sessions(WeekPlan? plan, {required bool arabic}) => [
        for (final session in plan?.sessions ?? const <PlanSession>[])
          if ((session.titleIn(arabic) ?? '').trim().isNotEmpty)
            AssignedSession(
              assignmentId: session.assignmentId ?? '',
              workoutId: session.workoutId ?? '',
              title: session.titleIn(arabic)!.trim(),
              scheduledFor: session.date,
              status: session.done ? 'done' : 'pending',
            ),
      ];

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
          child: LoadErrorState(
            title: l.loadErrorTitle,
            message: l.loadErrorBody,
            retryLabel: l.retry,
            onRetry: _load,
          ),
        ),
      );
    }
    final plan = _plan;
    return ClientPlanScreen(
      sessions: _sessions(plan, arabic: l.localeName.startsWith('ar')),
      coachName: plan?.coachName ?? '',
      onOpenSession: widget.onOpenSession,
    );
  }
}
