import 'package:flutter/material.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/row_chevron.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_plan.dart';
import '../memberships_controller.dart';

/// The tiers he sells. What a client picks on his profile comes from here, so
/// this is where a price is set.
class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key, this.controller});

  final MembershipsController? controller;

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  MembershipsController? _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
    if (_controller == null) {
      final repo = AppScope.of(context).memberships;
      if (repo != null) {
        _controller = MembershipsController(repo);
        _controller!.loadPlans();
      }
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return _body(context, null);
    return AnimatedBuilder(
        animation: controller, builder: (_, __) => _body(context, controller));
  }

  Widget _body(BuildContext context, MembershipsController? controller) {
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
    MembershipsController? controller,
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

  Widget _card(
    BuildContext context,
    AppLocalizations l,
    MembershipsController controller,
    CoachPlan plan,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _edit(context, controller, plan),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: plan.isRejected
                ? const Color(0x55E6171F)
                : plan.isPending
                    ? const Color(0x55FFC53D)
                    : plan.isActive
                        ? AppColors.hairline
                        : AppColors.divider,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: ScriptText(_name(l, plan),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.title.copyWith(
                              fontSize: 15,
                              color: plan.isActive
                                  ? Colors.white
                                  : AppColors.textDim,
                            )),
                      ),
                      const SizedBox(width: 8),
                      _statusChip(l, plan),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      ScriptText(Formatters.egp(plan.priceCents),
                          style: AppTypography.label.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.red)),
                      const SizedBox(width: 8),
                      ScriptText(_period(l, plan.intervalMonths),
                          style: AppTypography.caption.copyWith(fontSize: 11)),
                      if (plan.sessionsPerMonth != null) ...[
                        const SizedBox(width: 8),
                        ScriptText(l.sessionsPerMonth(plan.sessionsPerMonth!),
                            style:
                                AppTypography.caption.copyWith(fontSize: 11)),
                      ],
                      const SizedBox(width: 8),
                      Text(l.planFeaturesCount(plan.features.length),
                          style: AppTypography.caption.copyWith(fontSize: 11)),
                    ],
                  ),
                  // What the club wrote when it refused the tier, in its own
                  // words: a refusal with no reason is a dead end.
                  if (plan.isRejected &&
                      (plan.reviewNote?.trim().isNotEmpty ?? false)) ...[
                    const SizedBox(height: 8),
                    Container(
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
                                    fontSize: 11.5,
                                    height: 1.4,
                                    color: AppColors.red)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const RowChevron(),
          ],
        ),
      ),
    );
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
  Widget _statusChip(AppLocalizations l, CoachPlan plan) {
    final (label, color) = !plan.isActive
        ? (l.planRetired, AppColors.textDim)
        : plan.isRejected
            ? (l.planStatusRejected, AppColors.red)
            : plan.isPending
                ? (l.planStatusPending, AppColors.gold)
                : (l.planStatusApproved, AppColors.greenBright);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: ScriptText(label,
          style: AppTypography.caption.copyWith(
              fontSize: 10, fontWeight: FontWeight.w600, color: color)),
    );
  }

  String _period(AppLocalizations l, int months) =>
      months == 1 ? l.planPerMonth : l.planPerMonths(months);

  Future<void> _edit(BuildContext context, MembershipsController controller,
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

  final MembershipsController controller;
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
