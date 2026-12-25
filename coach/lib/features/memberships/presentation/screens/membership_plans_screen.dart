import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../di/memberships_module.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_plan.dart';
import '../memberships_cubit.dart';
import '../widgets/plan_editor.dart';

/// The tiers he sells. What a client picks on his profile comes from here, so
/// this is where a price is set.
class MembershipPlansScreen extends StatefulWidget {
  const MembershipPlansScreen({super.key, this.controller});

  final MembershipsCubit? controller;

  @override
  State<MembershipPlansScreen> createState() => _MembershipPlansScreenState();
}

class _MembershipPlansScreenState extends State<MembershipPlansScreen> {
  MembershipsCubit? _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
  }

  /// The screen is pushed bare from the profile and the dashboard, so it finds
  /// its own cubit in the scope. That lookup cannot happen in `initState`: an
  /// inherited widget is not available there, and asking for it throws.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    _controller = membershipsCubitOrNull();
    _controller?.loadPlans();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return _body(context, null);
    return BlocBuilder<MembershipsCubit, MembershipsState>(
        bloc: controller, builder: (_, __) => _body(context, controller));
  }

  Widget _body(BuildContext context, MembershipsCubit? controller) {
    final l = AppLocalizations.of(context);
    final plans = controller?.plans ?? const <CoachPlan>[];
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: controller == null
          ? null
          : FloatingActionButton(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              onPressed: () => _edit(context, controller, null),
              child: const Icon(Icons.add, size: 26),
            ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: CoachHeader(eyebrow: l.navProfile, title: l.plansTitle),
            ),
            Expanded(child: _content(context, l, controller, plans)),
          ],
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l,
    MembershipsCubit? controller,
    List<CoachPlan> plans,
  ) {
    if (controller == null) {
      return Center(
        child: EmptyState(
          icon: Icons.sell_outlined,
          title: l.plansTitle,
          body: l.plansNotConnected,
        ),
      );
    }
    if (controller.hasFailed && plans.isEmpty) {
      return Center(
        child: LoadErrorState(
          title: l.loadErrorTitle,
          message: l.loadErrorBody,
          retryLabel: l.retry,
          onRetry: controller.busy ? null : () => controller.loadPlans(),
        ),
      );
    }
    if (plans.isEmpty) {
      return Center(
        child: EmptyState(
          icon: Icons.sell_outlined,
          title: l.plansTitle,
          body: l.plansEmpty,
          action: TextButton(
            onPressed: () => _edit(context, controller, null),
            child: ScriptText(l.plansNew,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.red)),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
      itemCount: plans.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          _card(context, l, controller, plans[index]),
    );
  }

  /// One tier, drawn the way the client's memberships page draws it: the tier and
  /// its price on one side, what it includes on the other, and the review state on
  /// the card's corner.
  Widget _card(
    BuildContext context,
    AppLocalizations l,
    MembershipsCubit controller,
    CoachPlan plan,
  ) {
    final rejected = plan.isRejected;
    final dim = !plan.isActive;
    // What it includes, in the words the reader reads: the coach wrote both.
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final features =
        arabic && plan.featuresAr.isNotEmpty ? plan.featuresAr : plan.features;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _edit(context, controller, plan),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 15, 14, 14),
                decoration: BoxDecoration(
                  color: dim ? AppColors.surface : const Color(0xFF150E0F),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: rejected
                        ? const Color(0x55E6171F)
                        : plan.isPending
                            ? const Color(0x55FFC53D)
                            : AppColors.hairlineStrong,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(_tierIcon(plan.intervalMonths),
                        size: 18,
                        color: dim ? AppColors.textDim : AppColors.red),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 134,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(_name(l, plan),
                              maxLines: 2,
                              style: AppTypography.title.copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: dim ? AppColors.textDim : Colors.white,
                              )),
                          const SizedBox(height: 6),
                          // A price that never leaves its own box: the long
                          // tiers scale down rather than wrap.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                ScriptText(Formatters.egp(plan.priceCents, arabic: l.localeName.startsWith('ar')),
                                    style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: dim
                                            ? AppColors.textDim
                                            : AppColors.red)),
                                const SizedBox(width: 4),
                                ScriptText(_period(l, plan.intervalMonths),
                                    style: AppTypography.subtitle.copyWith(
                                        fontSize: 10.5,
                                        color: AppColors.textDim)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(children: [
                            Flexible(
                              child: ScriptText(l.planEdit,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.red)),
                            ),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 12, color: AppColors.red),
                          ]),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(width: 1, height: 62, color: AppColors.hairline),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final feature in features)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 7),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(_featureIcon(feature),
                                      size: 12, color: AppColors.textDim),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ScriptText(feature,
                                        style: AppTypography.subtitle.copyWith(
                                            fontSize: 11,
                                            height: 1.25,
                                            color: AppColors.textSecondary)),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // The state rides the card's corner, the way "selected" rides the
            // client's card, so it is read before anything inside the card.
            Positioned(top: -9, right: 12, child: _statusBadge(l, plan)),
          ],
        ),
        // What the club wrote when it refused the tier, in its own words: a
        // refusal with no reason is a dead end.
        if (rejected && (plan.reviewNote?.trim().isNotEmpty ?? false))
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: const Color(0x14E6171F),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 14, color: AppColors.red),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ScriptText(
                        '${l.planReviewRefused} ${plan.reviewNote!.trim()}',
                        style: AppTypography.caption.copyWith(
                            fontSize: 11.5, height: 1.4, color: AppColors.red)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  IconData _tierIcon(int months) {
    if (months >= 12) return Icons.diamond_outlined;
    if (months <= 1) return Icons.calendar_month_outlined;
    return Icons.workspace_premium_outlined;
  }

  IconData _featureIcon(String feature) {
    final f = feature.toLowerCase();
    if (f.contains('session') || f.contains('حصة') || f.contains('حصص')) {
      return Icons.fitness_center_rounded;
    }
    if (f.contains('follow') || f.contains('متابعة')) {
      return Icons.event_repeat_rounded;
    }
    if (f.contains('nutrition') || f.contains('أكل')) {
      return Icons.restaurant_rounded;
    }
    return Icons.check_circle_outline_rounded;
  }

  /// The tier's name in the reader's language, when the coach wrote both.
  String _name(AppLocalizations l, CoachPlan plan) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final nameAr = plan.nameAr?.trim() ?? '';
    if (arabic && nameAr.isNotEmpty) return nameAr;
    return plan.name;
  }

  /// Where the tier stands with the club. A retired tier says that first: it is
  /// off sale whether or not it was ever approved.
  Widget _statusBadge(AppLocalizations l, CoachPlan plan) {
    final (label, color) = !plan.isActive
        ? (l.planRetired, const Color(0xFF4A4A4A))
        : plan.isRejected
            ? (l.planStatusRejected, AppColors.red)
            : plan.isPending
                ? (l.planStatusPending, const Color(0xFFB8860B))
                : (l.planStatusApproved, const Color(0xFF1F8A4C));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: ScriptText(label,
          style: const TextStyle(
              fontSize: 9.5, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }

  String _period(AppLocalizations l, int months) =>
      months == 1 ? l.planPerMonth : l.planPerMonths(months);

  Future<void> _edit(BuildContext context, MembershipsCubit controller,
      CoachPlan? plan) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => PlanEditor(controller: controller, plan: plan),
    );
  }
}

/// The form for one tier. The length is only asked for on a new tier, because
/// the API sets it when the tier is created.
