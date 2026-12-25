import 'package:flutter/material.dart';

import '../../../clients/di/clients_module.dart';
import '../../../clients/presentation/clients_cubit.dart';
import '../../di/sessions_module.dart';
import '../sessions_cubit.dart';
import '../widgets/scheduled_workout_row.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../clients/domain/coach_client.dart';
import '../../domain/coach_session.dart';
import '../../domain/session_booking.dart';
import '../../../../core/observability/app_log.dart';

part 'session_schedule_screen_sections.dart';

/// Books a session with a client: who, when, how long, what he trains and
/// where.
///
/// This is an appointment on the calendar, not a template: the template picked
/// here is what the client will train that day, and it is stored on the session
/// so his app can show it.
class SessionScheduleScreen extends StatefulWidget {
  const SessionScheduleScreen({super.key});

  @override
  State<SessionScheduleScreen> createState() => _SessionScheduleScreenState();
}

class _SessionScheduleScreenState extends State<SessionScheduleScreen> {
  final _dateText = TextEditingController();
  final _timeText = TextEditingController();
  final _notes = TextEditingController();

  List<CoachClient> _clients = const [];
  List<CoachSession> _workouts = const [];
  Object? _failure;
  bool _loading = true;

  String? _clientId;
  late DateTime _date;
  late TimeOfDay _time;
  int _minutes = 60;
  CoachSession? _workout;
  bool _online = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = AppClock.now();
    _date = DateTime(now.year, now.month, now.day);
    // The next full hour, so the screen opens on a time a coach could actually
    // book instead of one that has already passed.
    _time = TimeOfDay(hour: (now.hour + 1) % 24, minute: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncFields();
    });
  }

  /// The scope is an inherited widget, so it cannot be read from `initState`:
  /// the read happens once, here, after the first build has a context.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _failure == null && _clients.isEmpty && !_asked) {
      _asked = true;
      _load();
    }
  }

  bool _asked = false;

  @override
  void dispose() {
    _dateText.dispose();
    _timeText.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      // Both lists come from the features that own them, not from the scope.
      final clientsCubit = clientsContainer<ClientsCubit>();
      final sessionsCubit = sessionsContainer<SessionsCubit>();
      await clientsCubit.load();
      await sessionsCubit.load();
      final clients = clientsCubit.clients;
      final workouts = sessionsCubit.sessions;
      if (!mounted) return;
      setState(() {
        _clients = clients;
        _workouts = workouts;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _failure = error;
        _loading = false;
      });
    }
  }

  /// Writes the picked date and time into the two fields, in the language the
  /// screen is speaking.
  void _syncFields() {
    final l = AppLocalizations.of(context);
    _dateText.text = DateLabels.day(l, _date);
    _timeText.text = _time.format(context);
  }

  Future<void> _pickDate() async {
    final now = AppClock.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 180)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.red,
            surface: AppColors.sheet,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => _date = picked);
    _syncFields();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.red,
            surface: AppColors.sheet,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => _time = picked);
    _syncFields();
  }

  Future<void> _pickWorkout() async {
    final picked = await showModalBottomSheet<_WorkoutPick>(
      context: context,
      backgroundColor: AppColors.sheet,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _WorkoutSheet(workouts: _workouts, chosen: _workout),
    );
    if (picked == null) return;
    setState(() => _workout = picked.workout);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: ScriptText(message)));
  }

  Future<void> _schedule() async {
    final l = AppLocalizations.of(context);
    // Who, when and for how long are the booking's rules
    // (domain/session_booking.dart); this only reports what it refuses.
    final booking = SessionBooking(
      clientId: _clientId,
      day: _date,
      start: _time,
      minutes: _minutes,
      workoutId: _workout?.id,
      location: _online ? l.scheduleOnline : l.scheduleAtGym,
      notes: _notes.text.trim(),
    );
    final problem = booking.problem();
    if (problem != null) {
      _toast(switch (problem) {
        BookingProblem.needsClient => l.scheduleClientRequired,
        BookingProblem.needsFutureTime => l.scheduleTimeFuture,
      });
      return;
    }
    setState(() => _saving = true);
    try {
      final booked = await sessionsContainer<SessionsCubit>().book(booking);
      if (!mounted) return;
      if (booked) {
        _toast(l.scheduleSaved);
        Navigator.of(context).pop(true);
        return;
      }
      setState(() => _saving = false);
      _toast(l.scheduleFailed);
    } catch (error, stack) {
      AppLog.warn('session_schedule_screen', error, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      _toast(l.scheduleFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: ScriptText(
                      l.newSession,
                      style: AppTypography.screenTitleFor(Directionality.of(context))
                          .copyWith(fontSize: 23),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _body(l)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: PrimaryButton(
                label: l.scheduleSessionAction,
                onPressed: (_saving || _loading || _failure != null) ? null : _schedule,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A field the coach taps instead of types: the date and the time open a
  /// picker, and the keyboard never covers the screen.
  Widget _field(String label, TextEditingController controller, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AbsorbPointer(
        child: CoachField(
          label: label,
          controller: controller,
          suffix: Icon(icon, size: 16, color: AppColors.textDim),
        ),
      ),
    );
  }

}

/// What the workout sheet closed with. Null inside means the coach chose to
/// book the session without a template; a null result from the sheet itself
/// means he dismissed it.
class _WorkoutPick {
  const _WorkoutPick(this.workout);

  final CoachSession? workout;
}

class _WorkoutSheet extends StatelessWidget {
  const _WorkoutSheet({required this.workouts, this.chosen});

  final List<CoachSession> workouts;
  final CoachSession? chosen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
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
            ScriptText(l.scheduleWorkout,
                style: AppTypography.screenTitleFor(Directionality.of(context))
                    .copyWith(fontSize: 20)),
            const SizedBox(height: 12),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  _row(context, null, l.scheduleNoWorkout),
                  for (final workout in workouts) _row(context, workout, workout.title),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, CoachSession? workout, String label) {
    final l = AppLocalizations.of(context);
    final selected = workout?.id == chosen?.id;
    return InkWell(
      onTap: () => Navigator.of(context).pop(_WorkoutPick(workout)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(fontSize: 13.5)),
                  if (workout != null)
                    ScriptText(l.exerciseCount(workout.exerciseCount),
                        style: AppTypography.caption.copyWith(fontSize: 10.5)),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_rounded, size: 18, color: AppColors.red),
          ],
        ),
      ),
    );
  }
}
