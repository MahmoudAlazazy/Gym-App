import 'package:flutter/material.dart';

import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/widgets/load_states.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workouts/presentation/screens/program_week_screen.dart';
import '../data/datasources/api_programme_source.dart';

/// The programme week, from the programme the coach actually sent: its title,
/// which week of it today falls in, and the days of that week.
///
/// The screen used to open with its demo week every time, whatever the coach
/// had set. Every day here comes from the server.
class ProgramWeekHost extends StatefulWidget {
  const ProgramWeekHost({super.key, this.source});

  final ApiProgrammeSource? source;

  @override
  State<ProgramWeekHost> createState() => _ProgramWeekHostState();
}

class _ProgramWeekHostState extends State<ProgramWeekHost> {
  Programme? _programme;
  bool _busy = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final source = widget.source;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final programme = source == null ? null : await source.load();
      if (!mounted) return;
      setState(() {
        _programme = programme;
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

  /// One row per day the coach set a session on. A day he left empty stays a
  /// rest day, and a day he only named keeps his label.
  List<ProgramDay> _days(Programme? programme) => [
        for (final day in programme?.days ?? const <ProgrammeDay>[])
          ProgramDay(
            dayOfWeek: day.dayOfWeek,
            workoutTitle: day.workoutTitle ?? day.label,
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
    final programme = _programme;
    return ProgramWeekScreen(
      programTitle: programme?.title,
      days: _days(programme),
      week: programme?.weekIndex ?? 1,
      weeks: programme?.weeks ?? 1,
      readOnly: true,
    );
  }
}
