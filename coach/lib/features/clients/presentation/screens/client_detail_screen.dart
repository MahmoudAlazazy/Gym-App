import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../di/clients_module.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/network_photo.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../chat/presentation/screens/chat_thread_screen.dart';
import '../../../nutrition/nutrition_plan_screen.dart';
import '../../../sessions/presentation/widgets/assign_sheet.dart';
import '../../domain/client_detail.dart';
import '../../domain/coach_client.dart';
import '../../domain/nutrition_targets.dart';
import '../answer_labels.dart';
import '../clients_cubit.dart';
import '../widgets/target_sheet.dart';
import '../widgets/client_detail_cards.dart';

/// One client, on the screen the coach works from: who he is, the four answers
/// that shape his plan, the numbers he eats to, and what he has sent in.
///
/// Everything here is his own data. A field he never answered says so, and a
/// number the coach has not set yet shows a dash, because a made-up value on
/// this screen becomes a made-up plan.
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
        widget.controller ?? clientsContainer<ClientDetailCubit>(param1: widget.clientId);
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
    final targets = detail?.targets ?? const ClientTargets();
    final numbers = targets.startingPoint;
    final meals = detail?.recentMeals ?? const <MealCheckIn>[];
    final plate = _firstPhoto(meals);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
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
                    padding: EdgeInsets.zero,
                    children: [
                      clientHero(
                        context: context,
                        l: l,
                        client: client,
                        unread: client.unreadMessages,
                        onBack: () => Navigator.of(context).maybePop(),
                        onBell: () => _openChat(context, client),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                        child: Column(
                          children: [
                            clientIdentityCard(context, l, client),
                            const SizedBox(height: 12),
                            clientStatTiles(l, detail?.client.answers),
                            const SizedBox(height: 12),
                            clientQuestionnaireCard(
                              context,
                              l,
                              detail?.client.answers,
                              onViewDetails: () => _openAnswersSheet(context, detail),
                            ),
                            const SizedBox(height: 12),
                            clientTargetsCard(
                              context: context,
                              l: l,
                              numbers: numbers,
                              waiting: targets.suggested != null,
                              plateUrl: plate,
                              onApprove: () => _openTargetSheet(
                                context,
                                controller,
                                targets.suggested ?? targets.approved,
                              ),
                            ),
                            const SizedBox(height: 12),
                            clientPlanCard(
                              context: context,
                              l: l,
                              onOpen: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => NutritionPlanScreen(
                                      clientId: client.id, clientName: client.name),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            clientMealsSection(
                              context: context,
                              l: l,
                              meals: meals,
                              onViewAll: () => _openMealsSheet(context, controller, meals),
                              onOpenMeal: (_) =>
                                  _openMealsSheet(context, controller, meals),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          clientActionBar(
            context: context,
            l: l,
            onAssign: () => AssignSheet.show(context, clientId: client.id),
            onChat: () => _openChat(context, client),
          ),
        ],
      ),
    );
  }

  static String? _firstPhoto(List<MealCheckIn> meals) {
    for (final meal in meals) {
      final url = meal.photoUrl;
      if (url != null && url.trim().isNotEmpty) return url;
    }
    return null;
  }

  /// The whole questionnaire, for the answers that do not fit on the page.
  Future<void> _openAnswersSheet(BuildContext context, ClientDetail? detail) {
    final l = AppLocalizations.of(context);
    final answers = detail?.client.answers;
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheet,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        maxChildSize: 0.9,
        builder: (sheet, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.hairlineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ScriptText(l.fromQuestionnaire,
                style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
            const SizedBox(height: 14),
            KeyValueRow(
                label: l.goal,
                value: AnswerLabels.goal(l, answers?.goal),
                emptyLabel: l.notAnswered),
            KeyValueRow(
                label: l.level,
                value: AnswerLabels.level(l, answers?.experience),
                emptyLabel: l.notAnswered),
            KeyValueRow(
                label: l.place,
                value: AnswerLabels.place(l, answers?.environment),
                emptyLabel: l.notAnswered),
            KeyValueRow(
                label: l.daysPerWeek,
                value: answers?.daysPerWeek?.toString(),
                emptyLabel: l.notAnswered),
            KeyValueRow(
                label: l.preferredTime,
                value: AnswerLabels.timeOfDay(l, answers?.preferredTime),
                emptyLabel: l.notAnswered),
            KeyValueRow(
                label: l.weightKg,
                value: answers?.weightKg == null
                    ? null
                    : l.kgUnit('${answers!.weightKg!.round()}'),
                emptyLabel: l.notAnswered),
            KeyValueRow(
                label: l.heightCm,
                value: answers?.heightCm == null
                    ? null
                    : l.cmUnit('${answers!.heightCm!.round()}'),
                emptyLabel: l.notAnswered),
            KeyValueRow(
                label: l.age, value: answers?.age?.toString(), emptyLabel: l.notAnswered),
            KeyValueRow(
                label: l.injuriesMedical,
                value: _text(answers?.injuries),
                emptyLabel: l.nothingReported),
            if (answers != null && !answers.completed)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: ScriptText(l.answersDraft,
                    style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.gold)),
              ),
          ],
        ),
      ),
    );
  }

  /// Every check-in he sent, newest first. The photo can still be taken off
  /// here: it is his entry, and the picture is the only part that goes.
  Future<void> _openMealsSheet(
    BuildContext context,
    ClientDetailCubit controller,
    List<MealCheckIn> meals,
  ) {
    final l = AppLocalizations.of(context);
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheet,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.9,
        builder: (sheet, scroll) => ListView.separated(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
          itemCount: meals.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (sheet, index) {
            if (index == 0) {
              return Column(
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.hairlineStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      ScriptText(l.recentMeals,
                          style: AppTypography.sectionTitle.copyWith(fontSize: 16)),
                    ],
                  ),
                ],
              );
            }
            final meal = meals[index - 1];
            return Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.surfaceInset,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: meal.photoUrl == null
                          ? const ColoredBox(
                              color: AppColors.surfaceCard,
                              child: Icon(Icons.restaurant_outlined,
                                  size: 18, color: AppColors.textDim),
                            )
                          : NetworkPhoto(
                              url: meal.photoUrl!,
                              fit: BoxFit.cover,
                              decodeWidth: (52 * MediaQuery.of(context).devicePixelRatio)
                                  .round(),
                              placeholder:
                                  const ColoredBox(color: AppColors.surfaceCard),
                              fallback: const ColoredBox(
                                color: AppColors.surfaceCard,
                                child: Icon(Icons.restaurant_outlined,
                                    size: 18, color: AppColors.textDim),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(
                          meal.libraryMealName ?? mealTypeLabel(l, meal.mealType),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label
                              .copyWith(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        ScriptText(
                          meal.calories == null
                              ? l.notAnswered
                              : l.kcalValue('${meal.calories}'),
                          maxLines: 1,
                          style: AppTypography.caption.copyWith(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  if (meal.photoUrl != null)
                    IconButton(
                      tooltip: l.removePhoto,
                      onPressed: () async {
                        Navigator.of(sheet).pop();
                        await _removeMealPhoto(context, meal);
                      },
                      icon: const Icon(Icons.hide_image_outlined,
                          size: 18, color: AppColors.textMuted),
                    ),
                ],
              ),
            );
          },
        ),
      ),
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
            child: Text(l.commonCancel, style: const TextStyle(color: AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l.removePhoto, style: const TextStyle(color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _controller?.removeMealPhoto(meal.id);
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
}
