import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../form_check/presentation/coach_clips_controller.dart';
import '../../../form_check/presentation/widgets/coach_clips_card.dart';
import '../../../onboarding/domain/entities/goal_profile.dart';
import '../../domain/entities/coach_client.dart';

/// What the questionnaire produced, shown to the coach before he writes a plan.
/// It is the client's current row of `client_goal_profiles`, read through
/// [ClientProfile.fromClient]; nothing here is invented when a field is empty.
class ClientProfile {
  const ClientProfile({
    required this.name,
    this.goal,
    this.level,
    this.daysPerWeek,
    this.place,
    this.weightKg,
    this.heightCm,
    this.age,
    this.injuryNote,
    this.preferredTime,
    this.hasAnswers = true,
    this.isComplete = true,
  });

  /// Builds what the screen shows from the client row the coach was given.
  factory ClientProfile.fromClient(CoachClient client) {
    final profile = client.goalProfile;
    if (profile == null) {
      return ClientProfile(name: client.fullName ?? 'Unnamed client', hasAnswers: false);
    }
    final answers = profile.answers;
    return ClientProfile(
      name: client.fullName ?? 'Unnamed client',
      goal: _goalLabel(answers.goal),
      level: _levelLabel(answers.experience),
      daysPerWeek: answers.daysPerWeek,
      place: _placeLabel(answers.environment),
      weightKg: answers.weightKg?.round(),
      heightCm: answers.heightCm?.round(),
      age: answers.age,
      injuryNote: answers.injuries,
      preferredTime: _capitalised(answers.preferredTime),
      isComplete: profile.isComplete,
    );
  }

  final String name;
  final String? goal;
  final String? level;
  final int? daysPerWeek;
  final String? place;
  final int? weightKg;
  final int? heightCm;
  final int? age;
  final String? injuryNote;
  final String? preferredTime;

  /// False when the client has not answered anything yet: the screen says so in
  /// one line instead of showing a card of empty fields.
  final bool hasAnswers;

  /// False while the questionnaire is a draft.
  final bool isComplete;

  static String? _goalLabel(FitnessGoal? goal) => switch (goal) {
        null => null,
        FitnessGoal.loseWeight => 'Lose weight',
        FitnessGoal.buildMuscle => 'Build muscle',
        FitnessGoal.getInShape => 'Get in shape',
        FitnessGoal.generalFitness => 'General fitness',
      };

  static String? _levelLabel(ExperienceLevel? level) => switch (level) {
        null => null,
        ExperienceLevel.beginner => 'Beginner',
        ExperienceLevel.intermediate => 'Intermediate',
        ExperienceLevel.advanced => 'Advanced',
      };

  static String? _placeLabel(TrainingEnvironment? place) => switch (place) {
        null => null,
        TrainingEnvironment.gym => 'At the gym',
        TrainingEnvironment.home => 'At home',
      };

  static String? _capitalised(String? value) {
    final text = value?.trim();
    if (text == null || text.isEmpty) return null;
    return text[0].toUpperCase() + text.substring(1);
  }
}

/// Coach-side client detail. The questionnaire informs the coach; it does not
/// generate a plan, and the coach is the only one who writes one.
class ClientDetailScreen extends StatelessWidget {
  const ClientDetailScreen({
    super.key,
    required this.profile,
    this.programTitle,
    this.programWeek,
    this.programWeeks,
    this.lastSession,
    this.onAssign,
    this.onTargets,
    this.clientId,
    this.clips,
  });

  final ClientProfile profile;
  final String? programTitle;
  final int? programWeek;
  final int? programWeeks;
  final String? lastSession;
  final VoidCallback? onAssign;

  /// Opens the nutrition targets for this client.
  final VoidCallback? onTargets;

  /// The row this client came from, needed to ask for his clips. Null on the
  /// design-only render, where there is no database to ask.
  final String? clientId;
  final CoachClipsController? clips;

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
                    child: const Icon(Icons.arrow_back, size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ScriptText(profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(fontSize: 19)),
                  ),
                  if (onTargets != null)
                    IconButton(
                      onPressed: onTargets,
                      tooltip: AppLocalizations.of(context).targetsTitle,
                      icon: const Icon(Icons.flag_outlined,
                          size: 20, color: AppColors.textSecondary),
                    ),
                  const Icon(Icons.chat_bubble_outline, size: 20, color: AppColors.textSecondary),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                children: [
                  _card(
                    title: AppLocalizations.of(context).fromQuestionnaire,
                    child: profile.hasAnswers
                        ? Column(
                            children: [
                              _kv('Goal', profile.goal),
                              _kv('Level', profile.level),
                              _kv('Days per week',
                                  profile.daysPerWeek == null ? null : '${profile.daysPerWeek}'),
                              _kv('Trains', profile.place),
                              if (profile.weightKg != null)
                                _kv('Weight', '${profile.weightKg} kg'),
                              if (profile.heightCm != null)
                                _kv('Height', '${profile.heightCm} cm'),
                              if (profile.age != null) _kv('Age', '${profile.age}'),
                              if (profile.preferredTime != null)
                                _kv('Preferred time', profile.preferredTime),
                              if (!profile.isComplete)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'He has not finished the questionnaire yet.',
                                          style: AppTypography.subtitle
                                              .copyWith(fontSize: 12, color: AppColors.textDim),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          )
                        : Text(
                            'No answers yet. He has not filled the questionnaire, so there is '
                            'nothing here to build a plan from.',
                            style: AppTypography.subtitle
                                .copyWith(fontSize: 13, height: 1.45, color: AppColors.textDim),
                          ),
                  ),
                  const SizedBox(height: 12),
                  if (profile.name.isNotEmpty)
                    CoachClipsCard(
                      clientId: clientId ?? '',
                      controller: clips,
                    ),
                  const SizedBox(height: 12),
                  _card(
                    title: AppLocalizations.of(context).injuriesMedical,
                    child: Text(
                      profile.injuryNote ?? 'Nothing reported.',
                      style: AppTypography.subtitle.copyWith(
                          fontSize: 13,
                          height: 1.45,
                          color: profile.injuryNote == null
                              ? AppColors.textDim
                              : Colors.white),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _card(
                    title: AppLocalizations.of(context).currentProgram,
                    child: programTitle == null
                        ? Text(AppLocalizations.of(context).noProgramYet,
                            style: AppTypography.subtitle.copyWith(fontSize: 13))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(programTitle!,
                                  style: AppTypography.label.copyWith(fontSize: 14)),
                              const SizedBox(height: 4),
                              Text(AppLocalizations.of(context).weekOfProgram(programWeek!, programWeeks!),
                                  style: AppTypography.subtitle.copyWith(fontSize: 12)),
                            ],
                          ),
                  ),
                  if (lastSession != null) ...[
                    const SizedBox(height: 12),
                    _card(
                      title: AppLocalizations.of(context).lastSession,
                      child: Text(lastSession!,
                          style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.4)),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                height: 46,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onAssign,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(AppLocalizations.of(context).assignProgram,
                      style: AppTypography.label.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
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
                  fontSize: 10.5, letterSpacing: 1.2, color: AppColors.textDim)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  /// One answer. A field the client left blank reads "Not answered" rather than
  /// showing an empty space that looks like an answer.
  Widget _kv(String k, String? v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 118,
            child: Text(k, style: AppTypography.subtitle.copyWith(fontSize: 12)),
          ),
          Expanded(
            child: Text(
              v ?? 'Not answered',
              style: v == null
                  ? AppTypography.subtitle.copyWith(fontSize: 13, color: AppColors.textDim)
                  : AppTypography.label.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
