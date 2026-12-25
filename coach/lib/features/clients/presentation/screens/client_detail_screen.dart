import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../chat/presentation/screens/chat_thread_screen.dart';
import '../../../nutrition/nutrition_plan_screen.dart';
import '../../../sessions/domain/coach_session.dart';
import '../../../sessions/presentation/widgets/assign_sheet.dart';
import '../../domain/client_answers.dart';
import '../../domain/client_detail.dart';
import '../../domain/coach_client.dart';
import '../../domain/nutrition_targets.dart';
import '../answer_labels.dart';
import '../clients_cubit.dart';
import '../widgets/target_sheet.dart';

/// One client: what he answered, what he is running, what is coming, and what
/// he has sent in. The coach reads it before he writes anything.
class ClientDetailScreen extends StatefulWidget {
  const ClientDetailScreen({super.key, required this.clientId, this.controller});

  final String clientId;
  final ClientDetailCubit? controller;

  @override
  State<ClientDetailScreen> createState() => _ClientDetailScreenState();
}

class _ClientDetailScreenState extends State<ClientDetailScreen> {
  ClientDetailCubit? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final controller =
        widget.controller ?? ClientDetailCubit(AppScope.of(context).clients, widget.clientId);
    _controller = controller;
    controller.load();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return BlocBuilder<ClientDetailCubit, ClientDetailState>(
      bloc: controller,
      builder: (context, _) => _body(context, controller),
    );
  }

  Widget _body(BuildContext context, ClientDetailCubit controller) {
    final l = AppLocalizations.of(context);
    final detail = controller.detail;
    final client = detail?.client ?? CoachClient(id: widget.clientId);
    final name = client.name.isEmpty ? l.clientNoName : client.name;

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
                    child: ScriptText(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(fontSize: 18)),
                  ),
                  IconButton(
                    onPressed: () => _openChat(context, client),
                    tooltip: l.openChat,
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 20, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: controller.hasFailed
                  ? Center(
                      child: LoadErrorState(
                        title: l.loadErrorTitle,
                        message: l.loadErrorBody,
                        retryLabel: l.retry,
                        onRetry: controller.busy ? null : controller.load,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      children: [
                        _identity(l, client),
                        const SizedBox(height: 12),
                        _answersCard(l, detail?.client.answers),
                        const SizedBox(height: 12),
                        _targetsCard(context, l, controller),
                        const SizedBox(height: 14),
                        _nutritionPlanCard(context, l, client),
                        const SizedBox(height: 12),
                        SectionCard(
                          title: l.injuriesMedical,
                          child: ScriptText(
                            _text(detail?.client.answers?.injuries) ?? l.nothingReported,
                            style: AppTypography.subtitle.copyWith(
                              fontSize: 13,
                              height: 1.5,
                              color: _text(detail?.client.answers?.injuries) == null
                                  ? AppColors.textDim
                                  : Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _programCard(l, client),
                        const SizedBox(height: 12),
                        _upcomingCard(l, detail?.upcoming ?? const []),
                        const SizedBox(height: 12),
                        _mealsCard(context, l, detail?.recentMeals ?? const []),
                      ],
                    ),
            ),
            _actions(context, l, client),
          ],
        ),
      ),
    );
  }

  Widget _identity(AppLocalizations l, CoachClient client) {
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

  Widget _answersCard(AppLocalizations l, ClientAnswers? answers) {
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

  /// His nutrition plan: the coach builds it out of the food catalogue and sends
  /// it, and the client reads the same plan in his own app.
  Widget _nutritionPlanCard(BuildContext context, AppLocalizations l, CoachClient client) {
    return SectionCard(
      title: l.nutritionPlanTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(l.nutritionPlanBlurb,
              style: AppTypography.subtitle
                  .copyWith(fontSize: 13, height: 1.5, color: AppColors.textDim)),
          const SizedBox(height: 12),
          PrimaryButton(
            label: l.nutritionPlanOpen,
            height: 44,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => NutritionPlanScreen(clientId: client.id, clientName: client.name),
            )),
          ),
        ],
      ),
    );
  }

  /// The numbers he eats to. A suggestion is shown with the inputs it came
  /// from, because the coach is being asked to judge numbers, not to trust them.
  Widget _targetsCard(BuildContext context, AppLocalizations l, ClientDetailCubit controller) {
    final targets = controller.detail?.targets ?? const ClientTargets();
    final suggested = targets.suggested;
    final approved = targets.approved;
    final numbers = targets.startingPoint;
    final inputs = suggested?.inputs;

    return SectionCard(
      title: l.targetsTitle,
      trailing: suggested != null
          ? ScriptText(l.targetsWaiting,
              style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.gold))
          : approved != null
              ? ScriptText(l.statusApproved,
                  style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.green))
              : null,
      child: numbers == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(l.targetsNone,
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 13, height: 1.5, color: AppColors.textDim)),
                const SizedBox(height: 12),
                _targetsButton(context, controller, l.setTargets, null),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(l.kcalValue('${numbers.energyKcal}'),
                    style: AppTypography.screenTitle
                        .copyWith(fontSize: 24, height: 1.1, color: AppColors.red)),
                const SizedBox(height: 6),
                ScriptText(
                  l.macroLine('${numbers.proteinG}', '${numbers.carbG}', '${numbers.fatG}'),
                  style: AppTypography.subtitle.copyWith(fontSize: 12.5),
                ),
                if (numbers.fibreG != null) ...[
                  const SizedBox(height: 3),
                  ScriptText('${l.fibreLabel}: ${l.gramsUnit('${numbers.fibreG}')}',
                      style: AppTypography.caption.copyWith(fontSize: 11)),
                ],
                if (inputs != null && (!inputs.isEmpty || inputs.usedFallbackWeight)) ...[
                  const SizedBox(height: 12),
                  Text(l.targetsSuggestedFrom,
                      style: AppTypography.label.copyWith(
                          fontSize: 10, letterSpacing: 1, color: AppColors.textDim)),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      if (AnswerLabels.goal(l, inputs.goal) != null)
                        _factChip('${l.goal}: ${AnswerLabels.goal(l, inputs.goal)!}'),
                      if (inputs.weightKg != null)
                        _factChip('${l.weightKg}: ${l.kgUnit('${inputs.weightKg!.round()}')}'),
                      if (inputs.heightCm != null)
                        _factChip('${l.heightCm}: ${l.cmUnit('${inputs.heightCm!.round()}')}'),
                      if (inputs.age != null) _factChip('${l.age}: ${inputs.age}'),
                      if (inputs.daysPerWeek != null)
                        _factChip('${l.daysPerWeek}: ${inputs.daysPerWeek}'),
                      if (inputs.usedFallbackWeight) _factChip(l.targetFallbackWeight),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                _targetsButton(
                  context,
                  controller,
                  suggested != null ? l.approveTargets : l.editTargets,
                  suggested ?? approved,
                ),
              ],
            ),
    );
  }

  Widget _factChip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.hairline),
        ),
        child: ScriptText(text, style: AppTypography.caption.copyWith(fontSize: 10.5)),
      );

  Widget _targetsButton(
    BuildContext context,
    ClientDetailCubit controller,
    String label,
    CoachNutritionTarget? start,
  ) {
    return PrimaryButton(
      key: const ValueKey<String>('targets-action'),
      label: label,
      height: 44,
      radius: 12,
      onPressed: controller.busy ? null : () => _openTargetSheet(context, controller, start),
    );
  }

  Future<void> _openTargetSheet(
    BuildContext context,
    ClientDetailCubit controller,
    CoachNutritionTarget? start,
  ) async {
    final l = AppLocalizations.of(context);
    final numbers = await TargetSheet.show(context, title: l.targetsApproveTitle, initial: start);
    if (numbers == null || !context.mounted) return;
    final saved = await controller.approveTargets(numbers);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: ScriptText(saved ? l.targetsSaved : l.targetsSaveFailed)),
    );
  }

  Widget _programCard(AppLocalizations l, CoachClient client) {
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

  Widget _upcomingCard(AppLocalizations l, List<Assignment> upcoming) {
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

  /// Asks before taking a client's photo off: it is his check-in, and the
  /// picture is the only part of it that goes.
  Future<void> _removeMealPhoto(BuildContext context, MealCheckIn meal) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: AppColors.sheet,
        title: ScriptText(l.removeMealPhotoTitle, style: AppTypography.sectionTitle),
        content: ScriptText(l.removeMealPhotoBody, style: AppTypography.bodyText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l.commonCancel,
                style: const TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l.removePhoto,
                style: const TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _controller?.removeMealPhoto(meal.id);
  }

  Widget _mealsCard(BuildContext context, AppLocalizations l, List<MealCheckIn> meals) {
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
                                    CachedNetworkImage(
                                        imageUrl: meal.photoUrl!,
                                        fit: BoxFit.cover,
                                        memCacheWidth: (104 *
                                                MediaQuery.of(context)
                                                    .devicePixelRatio)
                                            .round(),
                                        placeholder: (context, url) =>
                                            const ColoredBox(
                                                color: AppColors.surfaceCard),
                                        errorWidget: (context, url, error) =>
                                            const ColoredBox(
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
                                        onTap: () => _removeMealPhoto(context, meal),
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
                                meal.libraryMealName ?? _mealType(l, meal.mealType),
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

  Widget _actions(BuildContext context, AppLocalizations l, CoachClient client) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: () => AssignSheet.show(context, clientId: client.id),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
              ),
              child: ScriptText(l.assignSession,
                  style: AppTypography.label
                      .copyWith(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              onPressed: () => _openChat(context, client),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.hairlineStrong),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
              ),
              child: ScriptText(l.openChat,
                  style: AppTypography.label.copyWith(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  void _openChat(BuildContext context, CoachClient client) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadScreen(clientId: client.id, clientName: client.name),
      ),
    );
  }

  static String? _text(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  static String _mealType(AppLocalizations l, String type) => switch (type) {
        'breakfast' => l.mealBreakfast,
        'dinner' => l.mealDinner,
        'snack' => l.mealSnack,
        _ => l.mealLunch,
      };
}
