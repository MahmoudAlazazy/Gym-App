import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/network_photo.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/client_answers.dart';
import '../../domain/client_detail.dart';
import '../../domain/coach_client.dart';
import '../../domain/nutrition_targets.dart';
import '../answer_labels.dart';

/// The pieces a client's page is drawn from.
///
/// Each one takes what it draws and nothing else: the screen keeps the reads,
/// the sheets and the decisions, so a card never talks to the network.

const double _radius = 18;
const Color _cardFill = Color(0xFF121212);
const Color _wineFill = Color(0xFF1B0C0E);

BoxDecoration _cardDecoration({Gradient? gradient}) => BoxDecoration(
      color: gradient == null ? _cardFill : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(_radius),
      border: Border.all(color: AppColors.hairline),
    );

/// A chevron that points the way the reader reads.
Widget _chevron(BuildContext context,
    {double size = 15, Color color = AppColors.textSecondary}) {
  // The arrow points the way forward, so it turns around in Arabic. Material
  // mirrors a chevron on its own, so the glyph is pinned to a left-to-right
  // context or it would flip back the wrong way.
  final forward = Directionality.of(context) == TextDirection.rtl
      ? Icons.chevron_left_rounded
      : Icons.chevron_right_rounded;
  return Icon(forward,
      size: size, color: color, textDirection: TextDirection.ltr);
}

/* ------------------------------- the hero ------------------------------- */

/// The dark band the name sits on: a person in the gym, faded into the page.
///
/// The face is the app's own hero photo, not the client's, so it reads as a
/// backdrop rather than a portrait of him.
Widget clientHero({
  required BuildContext context,
  required AppLocalizations l,
  required CoachClient client,
  required int unread,
  required VoidCallback onBack,
  required VoidCallback onBell,
}) {
  final name = client.name.isEmpty ? l.clientNoName : client.name;
  return SizedBox(
    height: 176,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/home_coach.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(1, -0.72),
          errorBuilder: (_, __, ___) =>
              const ColoredBox(color: AppColors.surfaceDeep),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x59050505),
                Color(0x99050505),
                AppColors.background
              ],
              stops: [0, 0.72, 1],
            ),
          ),
        ),
        PositionedDirectional(
          top: 10,
          start: 12,
          end: 12,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _circleButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: onBack,
                child: const Icon(Icons.arrow_back_rounded,
                    size: 19, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ScriptText(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title
                            .copyWith(fontSize: 21, height: 1.1),
                      ),
                      const SizedBox(height: 3),
                      ScriptText(
                        l.fitnessClient,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _circleButton(
                    tooltip: l.openChat,
                    onTap: onBell,
                    child: const Icon(Icons.notifications_none_rounded,
                        size: 20, color: Colors.white),
                  ),
                  if (unread > 0)
                    PositionedDirectional(
                      top: 6,
                      end: 6,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: AppColors.background, width: 1.4),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _circleButton({
  required Widget child,
  required VoidCallback onTap,
  String? tooltip,
}) {
  return Tooltip(
    message: tooltip ?? '',
    child: Material(
      color: const Color(0x66000000),
      shape:
          const CircleBorder(side: BorderSide(color: AppColors.hairlineStrong)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Center(child: child)),
      ),
    ),
  );
}

/* ----------------------------- the identity ----------------------------- */

/// Who he is, what he bought, and how much he has trained this week.
Widget clientIdentityCard(
    BuildContext context, AppLocalizations l, CoachClient client) {
  final arabic = Localizations.localeOf(context).languageCode == 'ar';
  final plan = client.planNameIn(arabic);
  final name = client.name.isEmpty ? l.clientNoName : client.name;

  return Container(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
    decoration: _cardDecoration(
      gradient: const LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [_wineFill, _cardFill],
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 68,
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: const Color(0x66E6171F), width: 1.6),
                  ),
                  child: UserAvatar(name: client.name, size: 60),
                ),
              ),
              PositionedDirectional(
                bottom: 0,
                end: 2,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: _wineFill, width: 1.6),
                  ),
                  child: const Icon(Icons.workspace_premium_rounded,
                      size: 12, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title.copyWith(fontSize: 18, height: 1.1),
              ),
              if (plan != null) ...[
                const SizedBox(height: 7),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: const Color(0x26E6171F),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0x59E6171F)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_month_rounded,
                          size: 11, color: AppColors.red),
                      const SizedBox(width: 5),
                      ScriptText(
                        plan,
                        maxLines: 1,
                        style: AppTypography.caption.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.red),
                      ),
                    ],
                  ),
                ),
              ],
              if (client.joinedOn != null) ...[
                const SizedBox(height: 7),
                ScriptText(
                  l.joinedOn(DateLabels.short(l, client.joinedOn!)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption
                      .copyWith(fontSize: 10.5, color: AppColors.textMuted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 6),
        Container(width: 1, height: 56, color: AppColors.hairlineStrong),
        const SizedBox(width: 8),
        SizedBox(
          width: 88,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bar_chart_rounded,
                  size: 19, color: AppColors.red),
              const SizedBox(height: 6),
              ScriptText(
                l.sessionsThisWeek,
                textAlign: TextAlign.center,
                maxLines: 2,
                style:
                    AppTypography.caption.copyWith(fontSize: 8.5, height: 1.2),
              ),
              const SizedBox(height: 2),
              ScriptText(
                '${client.sessionsThisWeek}',
                style: AppTypography.title
                    .copyWith(fontSize: 24, height: 1, color: AppColors.red),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/* ------------------------------- the tiles ------------------------------- */

/// Goal, weight, height and age, in one row, each in its own tile.
Widget clientStatTiles(AppLocalizations l, ClientAnswers? answers) {
  final tiles = <({IconData icon, String label, String? value})>[
    (
      icon: Icons.fitness_center_rounded,
      label: l.goal,
      value: AnswerLabels.goal(l, answers?.goal)
    ),
    (
      icon: Icons.monitor_weight_outlined,
      label: l.weightKg,
      value: answers?.weightKg == null
          ? null
          : l.kgUnit('${answers!.weightKg!.round()}'),
    ),
    (
      icon: Icons.straighten_rounded,
      label: l.heightCm,
      value: answers?.heightCm == null
          ? null
          : l.cmUnit('${answers!.heightCm!.round()}'),
    ),
    (icon: Icons.cake_outlined, label: l.age, value: answers?.age?.toString()),
  ];

  return Row(
    children: [
      for (var i = 0; i < tiles.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
            decoration: BoxDecoration(
              color: _cardFill,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              children: [
                Icon(tiles[i].icon, size: 18, color: AppColors.textMuted),
                const SizedBox(height: 7),
                ScriptText(
                  tiles[i].label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(fontSize: 9.5),
                ),
                const SizedBox(height: 3),
                ScriptText(
                  tiles[i].value ?? l.notAnswered,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: tiles[i].value == null
                        ? AppColors.textDim
                        : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ],
  );
}

/* ---------------------------- the questionnaire ---------------------------- */

/// The four answers he gave that change what the coach writes for him.
Widget clientQuestionnaireCard(
  BuildContext context,
  AppLocalizations l,
  ClientAnswers? answers, {
  required VoidCallback onViewDetails,
}) {
  final fields = <({IconData icon, String label, String? value})>[
    (
      icon: Icons.bar_chart_rounded,
      label: l.level,
      value: AnswerLabels.level(l, answers?.experience),
    ),
    (
      icon: Icons.fitness_center_rounded,
      label: l.place,
      value: AnswerLabels.place(l, answers?.environment),
    ),
    (
      icon: Icons.calendar_month_rounded,
      label: l.daysPerWeek,
      value: answers?.daysPerWeek?.toString(),
    ),
    (
      icon: Icons.schedule_rounded,
      label: l.preferredTime,
      value: AnswerLabels.timeOfDay(l, answers?.preferredTime),
    ),
  ];

  Widget field(int index) {
    final f = fields[index];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(f.icon, size: 17, color: AppColors.red),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(f.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(fontSize: 11)),
              const SizedBox(height: 3),
              ScriptText(
                f.value ?? l.notAnswered,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: f.value == null ? AppColors.textDim : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  return Container(
    padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.assignment_outlined,
                size: 17, color: AppColors.red),
            const SizedBox(width: 8),
            Expanded(
              child: ScriptText(
                l.fromQuestionnaire,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sectionTitle.copyWith(fontSize: 13),
              ),
            ),
            const SizedBox(width: 6),
            _pillButton(context, l.viewDetails, onViewDetails),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  field(0),
                  const SizedBox(height: 14),
                  field(2),
                ],
              ),
            ),
            Container(
              width: 1,
              height: 78,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: AppColors.hairline,
            ),
            Expanded(
              child: Column(
                children: [
                  field(1),
                  const SizedBox(height: 14),
                  field(3),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _pillButton(BuildContext context, String label, VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(9, 5, 5, 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.hairlineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScriptText(label,
                maxLines: 1,
                style: AppTypography.caption.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            const SizedBox(width: 1),
            _chevron(context, size: 13, color: Colors.white),
          ],
        ),
      ),
    ),
  );
}

/* --------------------------- the nutrition targets --------------------------- */

/// What he eats to: the ring, the three macros, and the decision to approve.
///
/// The plate on the end is his own most recent check-in photo, when he has one.
/// Nothing is drawn there for a client who has never sent a meal.
/// How tall the approve button is, and how wide the plate is: the reference's
/// own proportions against the card's width.
const double _targetsButtonHeight = 32;
const double _targetsPlateWidth = 104;

Widget clientTargetsCard({
  required BuildContext context,
  required AppLocalizations l,
  required CoachNutritionTarget? numbers,
  required bool waiting,
  required String? plateUrl,
  required VoidCallback onApprove,
}) {
  final kcal = numbers?.energyKcal;

  return ClipRRect(
    borderRadius: BorderRadius.circular(_radius),
    child: Container(
      decoration: _cardDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [_wineFill, _cardFill],
        ),
      ),
      child: Stack(
        children: [
          // The plate runs from the card's top edge down to the button, and
          // bleeds off the end of the card, as the reference draws it.
          PositionedDirectional(
            end: 0,
            top: 0,
            bottom: _targetsButtonHeight + 12,
            width: _targetsPlateWidth,
            child: ShaderMask(
              shaderCallback: (rect) => LinearGradient(
                begin: Directionality.of(context) == TextDirection.rtl
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                end: Directionality.of(context) == TextDirection.rtl
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                colors: const [Colors.transparent, Colors.black],
                stops: const [0, 0.5],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: _plate(plateUrl),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _targetRing(l, kcal),
                const SizedBox(width: 10),
                Container(width: 1, height: 84, color: AppColors.hairline),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.local_florist_rounded,
                              size: 14, color: AppColors.red),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ScriptText(
                              l.targetsTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.label.copyWith(
                                  fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                            end: _targetsPlateWidth - 4),
                        child: Row(
                          children: [
                            _macroChip('P', numbers?.proteinG),
                            const SizedBox(width: 6),
                            _macroChip('C', numbers?.carbG),
                            const SizedBox(width: 6),
                            _macroChip('F', numbers?.fatG),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      _approveButton(context, l, waiting, onApprove),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// The plate beside the macros: the client's own check-in photo when there is
/// one, otherwise the food shot the app ships.
Widget _plate(String? url) {
  if (url == null) return const _FoodPhoto();
  return NetworkPhoto(
    url: url,
    fit: BoxFit.cover,
    decodeWidth: 208,
    placeholder: const _FoodPhoto(),
    fallback: const _FoodPhoto(),
  );
}

/// The food photo that ships with the app, used wherever a meal has no picture
/// of its own.
class _FoodPhoto extends StatelessWidget {
  const _FoodPhoto();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/meal_dish.jpg',
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          const ColoredBox(color: AppColors.surfaceCard),
    );
  }
}

Widget _targetRing(AppLocalizations l, int? kcal) {
  return SizedBox(
    width: 86,
    height: 86,
    child: Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: const Size(86, 86),
          painter: _RingPainter(progress: kcal == null ? 0.08 : 0.74),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.local_fire_department_rounded,
                size: 15, color: AppColors.red),
            const SizedBox(height: 2),
            ScriptText(
              kcal == null ? '—' : '$kcal',
              maxLines: 1,
              style: AppTypography.title.copyWith(
                  fontSize: kcal == null ? 20 : 23,
                  height: 1,
                  color: Colors.white),
            ),
            const SizedBox(height: 1),
            ScriptText('kcal',
                maxLines: 1,
                style: AppTypography.caption
                    .copyWith(fontSize: 9.5, color: AppColors.red)),
          ],
        ),
      ],
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3.5;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = const Color(0x1FFFFFFF);
    canvas.drawCircle(centre, radius, track);

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [AppColors.red, Color(0xFFFF5A5F)],
      ).createShader(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0, 1),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

Widget _macroChip(String letter, int? value) {
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          ScriptText(letter,
              maxLines: 1,
              style: AppTypography.caption
                  .copyWith(fontSize: 9.5, color: AppColors.textMuted)),
          const SizedBox(height: 2),
          // A target runs to four digits, and a chip on a small phone is
          // narrow: the number shrinks to fit rather than losing its last
          // digit to the edge.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: ScriptText(
              value == null ? '—' : '$value',
              maxLines: 1,
              style: AppTypography.label
                  .copyWith(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _approveButton(BuildContext context, AppLocalizations l, bool waiting,
    VoidCallback onTap) {
  return Material(
    key: const ValueKey<String>('targets-action'),
    color: AppColors.red,
    borderRadius: BorderRadius.circular(_targetsButtonHeight / 2),
    child: InkWell(
      borderRadius: BorderRadius.circular(_targetsButtonHeight / 2),
      onTap: onTap,
      child: SizedBox(
        height: _targetsButtonHeight,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(11, 0, 9, 0),
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  size: 16, color: Colors.white),
              const SizedBox(width: 7),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: ScriptText(
                    l.approveTargets,
                    maxLines: 1,
                    style: AppTypography.label.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),
              ),
              _chevron(context, size: 16, color: Colors.white),
            ],
          ),
        ),
      ),
    ),
  );
}

/* ---------------------------- the nutrition plan ---------------------------- */

Widget clientPlanCard({
  required BuildContext context,
  required AppLocalizations l,
  required VoidCallback onOpen,
}) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: _cardDecoration(),
    child: Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: const Color(0x26E6171F),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.menu_book_rounded,
              size: 15, color: AppColors.red),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(l.nutritionPlanTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sectionTitle
                      .copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 5),
              ScriptText(
                l.nutritionPlanBlurb,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style:
                    AppTypography.caption.copyWith(fontSize: 10, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _outlineButton(
            context, l.nutritionPlanOpenShort, Icons.menu_book_rounded, onOpen),
      ],
    ),
  );
}

Widget _outlineButton(
    BuildContext context, String label, IconData icon, VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(17),
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsetsDirectional.fromSTEB(6, 0, 3, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppColors.hairlineStrong),
        ),
        child: SizedBox(
          width: 73,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: Colors.white),
                const SizedBox(width: 4),
                ScriptText(label,
                    maxLines: 1,
                    style: AppTypography.label.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(width: 1),
                _chevron(context, size: 12, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/* ----------------------------- the meal check-ins ----------------------------- */

/// The newest meal he sent, as one row, with the way into the rest.
Widget clientMealsSection({
  required BuildContext context,
  required AppLocalizations l,
  required List<MealCheckIn> meals,
  required VoidCallback onViewAll,
  required void Function(MealCheckIn meal) onOpenMeal,
}) {
  final first = meals.isEmpty ? null : meals.first;

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Icon(Icons.restaurant_rounded, size: 18, color: AppColors.red),
          const SizedBox(width: 9),
          Expanded(
            child: ScriptText(l.recentMeals,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sectionTitle.copyWith(fontSize: 14.5)),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onViewAll,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(6, 2, 2, 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScriptText(l.viewAll,
                      maxLines: 1,
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.red)),
                  const SizedBox(width: 1),
                  _chevron(context, size: 14, color: AppColors.red),
                ],
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (first == null)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: _cardDecoration(),
          child: ScriptText(l.noMealsYet,
              style: AppTypography.caption
                  .copyWith(fontSize: 12, color: AppColors.textDim)),
        )
      else
        _mealRow(context, l, first, () => onOpenMeal(first)),
    ],
  );
}

/// The meal's picture on its own: the photo, dark around it, and a way out.
void _showPhoto(BuildContext context, MealCheckIn meal) {
  showDialog<void>(
    context: context,
    barrierColor: const Color(0xF2050505),
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Stack(
        alignment: Alignment.topRight,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: meal.photoUrl == null
                  ? const _FoodPhoto()
                  : NetworkPhoto(
                      url: meal.photoUrl!,
                      fit: BoxFit.cover,
                      decodeWidth: (MediaQuery.of(dialogContext).size.width *
                              MediaQuery.of(dialogContext).devicePixelRatio)
                          .round(),
                      placeholder: const _FoodPhoto(),
                      fallback: const _FoodPhoto(),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Material(
              color: const Color(0xCC050505),
              shape: const CircleBorder(),
              child: IconButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                tooltip:
                    MaterialLocalizations.of(dialogContext).closeButtonTooltip,
                icon: const Icon(Icons.close_rounded,
                    size: 20, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _mealRow(BuildContext context, AppLocalizations l, MealCheckIn meal,
    VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(_radius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            // The picture opens the picture; the rest of the row opens the
            // check-in. A tap on the photo is caught here before the row's own
            // gesture can take it.
            GestureDetector(
              onTap: () => _showPhoto(context, meal),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: meal.photoUrl == null
                      ? const _FoodPhoto()
                      : NetworkPhoto(
                          url: meal.photoUrl!,
                          fit: BoxFit.cover,
                          decodeWidth:
                              (76 * MediaQuery.of(context).devicePixelRatio)
                                  .round(),
                          placeholder: const _FoodPhoto(),
                          fallback: const _FoodPhoto(),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 12),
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
            _chevron(context, size: 18, color: AppColors.textMuted),
          ],
        ),
      ),
    ),
  );
}

/* ------------------------------- the actions ------------------------------- */

/// The two things a coach does from this page, held at the bottom.
Widget clientActionBar({
  required BuildContext context,
  required AppLocalizations l,
  required VoidCallback onAssign,
  required VoidCallback onChat,
}) {
  return Container(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
    decoration: const BoxDecoration(
      color: AppColors.background,
      border: Border(top: BorderSide(color: AppColors.hairline)),
    ),
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: ElevatedButton.icon(
            onPressed: onAssign,
            icon: const Icon(Icons.person_add_alt_1_rounded,
                size: 18, color: Colors.white),
            label: ScriptText(l.assignSession,
                maxLines: 1,
                style: AppTypography.label.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: OutlinedButton.icon(
            onPressed: onChat,
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
            label: ScriptText(l.openChat,
                maxLines: 1,
                style: AppTypography.label
                    .copyWith(fontSize: 12.5, fontWeight: FontWeight.w600)),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: AppColors.hairlineStrong),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    ),
  );
}

String mealTypeLabel(AppLocalizations l, String type) => switch (type) {
      'breakfast' => l.mealBreakfast,
      'dinner' => l.mealDinner,
      'snack' => l.mealSnack,
      _ => l.mealLunch,
    };
