import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../domain/entities/workout_draft.dart';
import '../../domain/usecases/workout_usecases.dart';
import '../widgets/workout_picker_sheet.dart';

/// One day of a weekly program: a workout or a rest day.
class ProgramDay {
  ProgramDay({required this.dayOfWeek, this.workoutTitle, this.workoutId});

  final int dayOfWeek; // 1 = Monday
  String? workoutTitle; // null = rest
  String? workoutId; // workouts.id, needed to save the program day

  bool get isRest => workoutTitle == null;
}

/// Coach-side weekly assembly: seven days, each holding a workout or a rest,
/// across the program's weeks, ending in assign-to-client.
class ProgramWeekScreen extends StatefulWidget {
  const ProgramWeekScreen({
    super.key,
    this.programTitle,
    this.days = const [],
    this.week = 1,
    this.weeks = 4,
    this.onAssign,
    this.loadMyWorkouts,
    this.createProgram,
    this.onAssignRequested,
    this.readOnly = false,
  });

  /// Null means the demo title, in the app's language.
  final String? programTitle;
  final List<ProgramDay> days;
  final int week;
  final int weeks;
  final VoidCallback? onAssign;

  /// When set, Assign saves the program first, then asks for the client.
  final LoadMyWorkouts? loadMyWorkouts;
  final CreateProgram? createProgram;
  final void Function(String programId)? onAssignRequested;

  /// The client's copy: the coach set this week, so there is nothing to edit,
  /// nothing to assign and no draft badge.
  final bool readOnly;

  @override
  State<ProgramWeekScreen> createState() => _ProgramWeekScreenState();
}

class _ProgramWeekScreenState extends State<ProgramWeekScreen> {
  late final List<ProgramDay> _days =
      widget.days.isEmpty ? _demoDays() : [...widget.days];

  /// The reference week, named in the app's language.
  List<ProgramDay> _demoDays() {
    final l = AppLocalizations.of(context);
    return [
      ProgramDay(dayOfWeek: 1, workoutTitle: l.demoPushDay),
      ProgramDay(dayOfWeek: 2, workoutTitle: l.demoPullDay),
      ProgramDay(dayOfWeek: 3, workoutTitle: l.demoLegsDay),
      ProgramDay(dayOfWeek: 4),
      ProgramDay(dayOfWeek: 5, workoutTitle: l.demoFullBody),
      ProgramDay(dayOfWeek: 6),
      ProgramDay(dayOfWeek: 7),
    ];
  }

  late int _week = widget.week;

  static const _names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _namesAr = [
    'اتنين',
    'تلات',
    'أربع',
    'خميس',
    'جمعة',
    'سبت',
    'حد'
  ];

  List<String> _dayNames(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar' ? _namesAr : _names;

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
                    child: Text(
                        widget.programTitle ??
                            AppLocalizations.of(context).demoProgramTitle,
                        // Never an ellipsis: the programme's own name wraps.
                        style: AppTypography.title
                            .copyWith(fontSize: 18, height: 1.15)),
                  ),
                  if (!widget.readOnly && widget.createProgram == null)
                    const DemoBadge(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              // Wrapped, not scrolled: a week chip is never cut at the edge of
              // the screen in either language.
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < widget.weeks; i++)
                    GestureDetector(
                      onTap: () => setState(() => _week = i + 1),
                      child: Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _week == i + 1
                              ? AppColors.wine
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                              color: _week == i + 1
                                  ? AppColors.red
                                  : AppColors.hairlineStrong),
                        ),
                        child: Text(
                            AppLocalizations.of(context).weekNumber(i + 1),
                            style: AppTypography.label.copyWith(
                                fontSize: 12.5,
                                color: _week == i + 1
                                    ? AppColors.red
                                    : Colors.white)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                itemCount: _days.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final d = _days[i];
                  return GestureDetector(
                    onTap: widget.readOnly ? null : () => _pickWorkout(i),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: d.isRest
                                ? AppColors.hairline
                                : const Color(0x33E6171F)),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 44,
                            child: Text(_dayNames(context)[i],
                                style: AppTypography.subtitle
                                    .copyWith(fontSize: 12)),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                                d.workoutTitle ??
                                    AppLocalizations.of(context).demoRestDay,
                                style: AppTypography.label.copyWith(
                                    fontSize: 14,
                                    color: d.isRest
                                        ? AppColors.textSecondary
                                        : Colors.white)),
                          ),
                          if (!widget.readOnly)
                            Icon(d.isRest ? Icons.add : Icons.edit_outlined,
                                size: 16,
                                color: d.isRest
                                    ? AppColors.textDim
                                    : AppColors.textSecondary),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (!widget.readOnly)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: SizedBox(
                  height: 46,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _assign,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(AppLocalizations.of(context).assignToClient,
                        style: AppTypography.label.copyWith(
                            fontSize: 14.5, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickWorkout(int index) async {
    final l = AppLocalizations.of(context);
    final loadMyWorkouts = widget.loadMyWorkouts;
    final choice = await showModalBottomSheet<({String? id, String label})>(
      context: context,
      backgroundColor: AppColors.sheet,
      builder: (context) => WorkoutPickerSheet(
        loadMyWorkouts: loadMyWorkouts,
        workouts: loadMyWorkouts == null
            ? [
                (id: 'demo-push', title: l.demoPushDay, exerciseCount: 4),
                (id: 'demo-pull', title: l.demoPullDay, exerciseCount: 5),
                (id: 'demo-legs', title: l.demoLegsDay, exerciseCount: 5),
                (id: 'demo-full', title: l.demoFullBody, exerciseCount: 4),
              ]
            : const [],
      ),
    );
    if (choice == null) return;
    setState(() {
      _days[index].workoutTitle = choice.id == null ? null : choice.label;
      _days[index].workoutId = choice.id;
    });
  }

  Future<void> _assign() async {
    final createProgram = widget.createProgram;
    if (createProgram == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).demoProgramNotSaved),
        backgroundColor: AppColors.surfaceCard,
      ));
      widget.onAssign?.call();
      return;
    }
    final result = await createProgram(ProgramDraft(
      title:
          widget.programTitle ?? AppLocalizations.of(context).demoProgramTitle,
      weeks: widget.weeks,
      days: [
        for (final d in _days)
          if (d.workoutId != null)
            ProgramDayDraft(
                dayOfWeek: d.dayOfWeek,
                workoutId: d.workoutId,
                label: d.workoutTitle),
      ],
    ));
    if (!mounted) return;
    result.fold(
      (programId) => widget.onAssignRequested?.call(programId),
      (error) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).programSaveFailed),
        backgroundColor: AppColors.surfaceCard,
      )),
    );
  }
}
