import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_plan.dart';
import '../memberships_cubit.dart';
import '../plan_editor_cubit.dart';

/// The sheet that writes or retires a tier: its name in both languages, its
/// price, its length and what it includes.
class PlanEditor extends StatefulWidget {
  const PlanEditor({required this.controller, this.plan});

  final MembershipsCubit controller;
  final CoachPlan? plan;

  @override
  State<PlanEditor> createState() => PlanEditorState();
}

class PlanEditorState extends State<PlanEditor> {
  late final TextEditingController _name;
  late final TextEditingController _nameAr;
  late final TextEditingController _featuresAr;
  late final TextEditingController _price;
  late final TextEditingController _sessions;
  late final TextEditingController _features;
  late final PlanFormCubit _cubit;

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
    _cubit = PlanFormCubit(
      name: plan?.name ?? '',
      price: plan == null ? '' : (plan.priceCents ~/ 100).toString(),
      interval: plan?.intervalMonths ?? 1,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _nameAr.dispose();
    _featuresAr.dispose();
    _price.dispose();
    _sessions.dispose();
    _features.dispose();
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    return BlocBuilder<PlanFormCubit, PlanFormState>(
      bloc: _cubit,
      builder: (context, draft) => _form(l, controller, draft),
    );
  }

  Widget _form(
    AppLocalizations l,
    MembershipsCubit controller,
    PlanFormState draft,
  ) {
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
              onChanged: _cubit.setName,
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
              onChanged: _cubit.setPrice,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _sessions,
              keyboardType: TextInputType.number,
              style: AppTypography.bodyText.copyWith(fontSize: 13.5),
              decoration: InputDecoration(labelText: l.planSessionsLabel),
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
                      selected: draft.interval == months,
                      onSelected: (_) => _cubit.setInterval(months),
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
              onPressed: _cubit.canSave(busy: widget.controller.busy) ? _save : null,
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

  Future<void> _save() async {
    final price = int.tryParse(_price.text.trim()) ?? 0;
    final sessions = int.tryParse(_sessions.text.trim());
    final features = _lines(_features.text);
    final featuresAr = _lines(_featuresAr.text);
    final ok = await widget.controller.save(CoachPlanDraft(
      id: widget.plan?.id,
      name: _name.text.trim(),
      priceCents: price * 100,
      intervalMonths: _cubit.state.interval,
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
    _cubit.retiring(true);
    final ok = await widget.controller.retire(plan.id);
    if (!mounted) return;
    _cubit.retiring(false);
    if (ok) await Navigator.of(context).maybePop();
  }
}
