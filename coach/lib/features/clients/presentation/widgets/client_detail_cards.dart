import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/network_photo.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../sessions/domain/coach_session.dart';
import '../../domain/client_answers.dart';
import '../../domain/client_detail.dart';
import '../../domain/coach_client.dart';
import '../answer_labels.dart';

/// The cards a client's page is made of, out of the screen.
///
/// Each one draws one thing about one client and takes what it draws; the screen
/// keeps the state, the reads and the sheet that removes a photo.

Widget clientIdentity(
  BuildContext context,
  AppLocalizations l,
  CoachClient client,
) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFF1B0C0E), AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          UserAvatar(name: client.name, photoUrl: client.avatarUrl, size: 54),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(client.name.isEmpty ? l.clientNoName : client.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(fontSize: 17)),
                const SizedBox(height: 5),
                Row(
                  children: [
                    if (client.planName != null) ...[
                      Flexible(
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 38),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: const Color(0x1AE6171F),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: const Color(0x55E6171F)),
                          ),
                          child: ScriptText(
                              client.planNameIn(
                                      Localizations.localeOf(context)
                                              .languageCode ==
                                          'ar') ??
                                  client.planName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption
                                  .copyWith(fontSize: 10, color: AppColors.red)),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (client.joinedOn != null)
                      Flexible(
                        child: ScriptText(
                          l.joinedOn(DateLabels.short(l, client.joinedOn!)),
                          style: AppTypography.caption.copyWith(fontSize: 10.5),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ScriptText('${client.sessionsThisWeek}',
                  style: AppTypography.screenTitle.copyWith(
                      fontSize: 26, height: 1, fontStyle: FontStyle.normal, color: AppColors.red)),
              const SizedBox(height: 2),
              ScriptText(l.sessionsThisWeek,
                  style: AppTypography.caption.copyWith(fontSize: 9.5)),
            ],
          ),
        ],
      ),
    );
  }

Widget clientAnswersCard(AppLocalizations l, ClientAnswers? answers) {
    if (answers == null) {
      return SectionCard(
        title: l.fromQuestionnaire,
        child: ScriptText(l.noAnswersYet,
            style: AppTypography.subtitle
                .copyWith(fontSize: 13, height: 1.5, color: AppColors.textDim)),
      );
    }
    return SectionCard(
      title: l.fromQuestionnaire,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeyValueRow(label: l.goal, value: AnswerLabels.goal(l, answers.goal), emptyLabel: l.notAnswered),
          KeyValueRow(label: l.level, value: AnswerLabels.level(l, answers.experience), emptyLabel: l.notAnswered),
          KeyValueRow(
            label: l.daysPerWeek,
            value: answers.daysPerWeek?.toString(),
            emptyLabel: l.notAnswered,
          ),
          KeyValueRow(label: l.place, value: AnswerLabels.place(l, answers.environment), emptyLabel: l.notAnswered),
          KeyValueRow(
            label: l.weightKg,
            value: answers.weightKg == null ? null : l.kgUnit('${answers.weightKg!.round()}'),
            emptyLabel: l.notAnswered,
          ),
          KeyValueRow(
            label: l.heightCm,
            value: answers.heightCm == null ? null : l.cmUnit('${answers.heightCm!.round()}'),
            emptyLabel: l.notAnswered,
          ),
          KeyValueRow(label: l.age, value: answers.age?.toString(), emptyLabel: l.notAnswered),
          KeyValueRow(
            label: l.preferredTime,
            value: AnswerLabels.timeOfDay(l, answers.preferredTime),
            emptyLabel: l.notAnswered,
          ),
          if (!answers.completed)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: ScriptText(l.answersDraft,
                  style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.gold)),
            ),
        ],
      ),
    );
  }

Widget clientProgramCard(AppLocalizations l, CoachClient client) {
    return SectionCard(
      title: l.currentProgram,
      child: client.hasProgram
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(client.programTitle!,
                    style: AppTypography.label.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700)),
                if (client.programWeek != null && client.programWeeks != null) ...[
                  const SizedBox(height: 4),
                  ScriptText(l.weekOfProgram(client.programWeek!, client.programWeeks!),
                      style: AppTypography.subtitle.copyWith(fontSize: 12)),
                ],
              ],
            )
          : ScriptText(l.noProgramYet,
              style: AppTypography.subtitle.copyWith(fontSize: 13, color: AppColors.textDim)),
    );
  }

Widget clientUpcomingCard(AppLocalizations l, List<Assignment> upcoming) {
    return SectionCard(
      title: l.upcomingSessions,
      child: upcoming.isEmpty
          ? ScriptText(l.noUpcoming,
              style: AppTypography.subtitle.copyWith(fontSize: 13, color: AppColors.textDim))
          : Column(
              children: [
                for (var i = 0; i < upcoming.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i == upcoming.length - 1 ? 0 : 10),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceRaised,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ScriptText('${upcoming[i].scheduledFor.day}',
                              style: AppTypography.label.copyWith(fontSize: 13)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ScriptText(upcoming[i].title.isEmpty ? l.noProgramYet : upcoming[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.label.copyWith(fontSize: 13.5)),
                              const SizedBox(height: 2),
                              ScriptText(
                                '${DateLabels.day(l, upcoming[i].scheduledFor)} · '
                                '${DateLabels.time(upcoming[i].scheduledFor)}',
                                style: AppTypography.caption.copyWith(fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.check_circle_outline,
                            size: 15,
                            color: upcoming[i].sent ? AppColors.green : AppColors.textDim),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

Widget clientMealsCard(
  BuildContext context,
  AppLocalizations l,
  List<MealCheckIn> meals, {
  required void Function(MealCheckIn meal) onRemovePhoto,
}) {
    return SectionCard(
      title: l.recentMeals,
      child: meals.isEmpty
          ? ScriptText(l.noMealsYet,
              style: AppTypography.subtitle.copyWith(fontSize: 13, color: AppColors.textDim))
          : SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: meals.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final meal = meals[index];
                  return Container(
                    width: 104,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 74,
                          width: double.infinity,
                          child: meal.photoUrl == null
                              ? const ColoredBox(
                                  color: AppColors.surfaceCard,
                                  child: Icon(Icons.restaurant_outlined,
                                      size: 20, color: AppColors.textDim),
                                )
                              : Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    NetworkPhoto(
                                        url: meal.photoUrl!,
                                        fit: BoxFit.cover,
                                        decodeWidth: (104 *
                                                MediaQuery.of(context)
                                                    .devicePixelRatio)
                                            .round(),
                                        placeholder: const ColoredBox(
                                            color: AppColors.surfaceCard),
                                        fallback: const ColoredBox(
                                              color: AppColors.surfaceCard,
                                              child: Icon(
                                                  Icons.restaurant_outlined,
                                                  size: 20,
                                                  color: AppColors.textDim),
                                            )),
                                    // The wrong photo can be the client's own
                                    // mistake; the coach can take it off without
                                    // touching the entry.
                                    Positioned(
                                      top: 2,
                                      left: 2,
                                      child: GestureDetector(
                                        onTap: () => onRemovePhoto(meal),
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.close_rounded,
                                              size: 13, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ScriptText(
                                meal.libraryMealName ?? mealTypeLabel(l, meal.mealType),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.label.copyWith(fontSize: 11.5),
                              ),
                              const SizedBox(height: 2),
                              ScriptText(
                                meal.calories == null ? l.notAnswered : l.kcalValue('${meal.calories}'),
                                style: AppTypography.caption.copyWith(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }

String mealTypeLabel(AppLocalizations l, String type) => switch (type) {
        'breakfast' => l.mealBreakfast,
        'dinner' => l.mealDinner,
        'snack' => l.mealSnack,
        _ => l.mealLunch,
      };
