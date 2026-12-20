import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_plan.dart';
import '../memberships_cubit.dart';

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
    final repo = AppScope.of(context).memberships;
    if (repo == null) return;
    _controller = MembershipsCubit(repo);
    _controller!.loadPlans();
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
      builder: (_) => _PlanEditor(controller: controller, plan: plan),
    );
  }
}

/// The form for one tier. The length is only asked for on a new tier, because
/// the API sets it when the tier is created.
class _PlanEditor extends StatefulWidget {
  const _PlanEditor({required this.controller, this.plan});

  final MembershipsCubit controller;
  final CoachPlan? plan;

  @override
  State<_PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<_PlanEditor> {
  late final TextEditingController _name;
  late final TextEditingController _nameAr;
  late final TextEditingController _featuresAr;
  late final TextEditingController _price;
  late final TextEditingController _sessions;
  late final TextEditingController _features;
  late int _interval;
  bool _retired = false;

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    _name = TextEditingController(text: plan?.name ?? '');
    _nameAr = TextEditingController(text: plan?.nameAr ?? '');
    _featuresAr =
        TextEditingController(text: plan?.featuresAr.join('\n') ?? '');
    _price = TextEditingController(
        text: plan == null ? '' : (plan.priceCents ~/ 100).toString());
    _sessions =
        TextEditingController(text: plan?.sessionsPerMonth?.toString() ?? '');
    _features = TextEditingController(text: plan?.features.join('\n') ?? '');
    _interval = plan?.intervalMonths ?? 1;
  }

  @override
  void dispose() {
    _name.dispose();
    _nameAr.dispose();
    _featuresAr.dispose();
    _price.dispose();
    _sessions.dispose();
    _features.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ScriptText(widget.plan == null ? l.plansNew : l.planEdit,
                style: AppTypography.sectionTitle.copyWith(fontSize: 20)),
            const SizedBox(height: 14),
            TextField(
              controller: _name,
              style: AppTypography.bodyText.copyWith(fontSize: 13.5),
              decoration: InputDecoration(labelText: l.planNameLabel),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameAr,
              style: AppTypography.bodyText.copyWith(fontSize: 13.5),
              decoration: InputDecoration(labelText: l.planNameArLabel),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              style: AppTypography.bodyText.copyWith(fontSize: 13.5),
              decoration: InputDecoration(labelText: l.planPriceLabel),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _sessions,
              keyboardType: TextInputType.number,
              style: AppTypography.bodyText.copyWith(fontSize: 13.5),
              decoration: InputDecoration(labelText: l.planSessionsLabel),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.plan == null) ...[
              const SizedBox(height: 14),
              ScriptText(l.planLengthLabel,
                  style: AppTypography.caption.copyWith(fontSize: 11.5)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final months in const [1, 3, 6, 12])
                    ChoiceChip(
                      label: ScriptText(
                          months == 1
                              ? l.planPerMonth
                              : l.planPerMonths(months),
                          style: AppTypography.label.copyWith(fontSize: 12)),
                      selected: _interval == months,
                      onSelected: (_) => setState(() => _interval = months),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _features,
              minLines: 2,
              maxLines: 5,
              style: AppTypography.bodyText.copyWith(fontSize: 13.5),
              decoration: InputDecoration(
                labelText: l.planFeaturesLabel,
                helperText: l.planFeaturesHelper,
                helperMaxLines: 2,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _featuresAr,
              minLines: 2,
              maxLines: 5,
              style: AppTypography.bodyText.copyWith(fontSize: 13.5),
              decoration: InputDecoration(
                labelText: l.planFeaturesArLabel,
                helperText: l.planFeaturesHelper,
                helperMaxLines: 2,
              ),
            ),
            const SizedBox(height: 12),
            // What saving does, said before he presses it: a change is a review,
            // not a price change that goes live on its own.
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  const Icon(Icons.schedule_rounded,
                      size: 14, color: AppColors.gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ScriptText(l.planReviewNotice,
                        style: AppTypography.caption.copyWith(
                            fontSize: 11.5,
                            color: AppColors.textDim,
                            height: 1.35)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: controller.busy ? l.commonSaving : l.planSaveForReview,
              onPressed: _canSave() ? _save : null,
            ),
            if (widget.plan != null && widget.plan!.isActive) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: controller.busy ? null : _retire,
                  child: ScriptText(l.planRetire,
                      style: AppTypography.label
                          .copyWith(fontSize: 13, color: AppColors.red)),
                ),
              ),
            ],
            if (controller.hasFailed) ...[
              const SizedBox(height: 8),
              ScriptText(l.saveFailed,
                  style: AppTypography.caption
                      .copyWith(fontSize: 12, color: AppColors.red)),
            ],
          ],
        ),
      ),
    );
  }

  /// One feature per line, the same way the coach types them.
  List<String> _lines(String text) => text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  bool _canSave() {
    if (widget.controller.busy || _retired) return false;
    if (_name.text.trim().length < 2) return false;
    final price = int.tryParse(_price.text.trim());
    return price != null && price >= 0;
  }

  Future<void> _save() async {
    final price = int.tryParse(_price.text.trim()) ?? 0;
    final sessions = int.tryParse(_sessions.text.trim());
    final features = _lines(_features.text);
    final featuresAr = _lines(_featuresAr.text);
    final ok = await widget.controller.save(CoachPlanDraft(
      id: widget.plan?.id,
      name: _name.text.trim(),
      priceCents: price * 100,
      intervalMonths: _interval,
      sessionsPerMonth: sessions,
      features: features,
      nameAr: _nameAr.text.trim(),
      featuresAr: featuresAr,
    ));
    if (!mounted) return;
    if (ok) await Navigator.of(context).maybePop();
  }

  Future<void> _retire() async {
    final plan = widget.plan;
    if (plan == null) return;
    setState(() => _retired = true);
    final ok = await widget.controller.retire(plan.id);
    if (!mounted) return;
    setState(() => _retired = false);
    if (ok) await Navigator.of(context).maybePop();
  }
}
