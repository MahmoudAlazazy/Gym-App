import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/membership_plan.dart';
import '../memberships_controller.dart';
import 'membership_confirmation_screen.dart';

/// Reference: "MEMBERSHIPS" - his tier structure, EGP prices, reached from
/// Profile. Checkout is not connected yet, so choosing a tier says so plainly
/// instead of pretending a payment happened.
class MembershipsScreen extends StatefulWidget {
  const MembershipsScreen({super.key, this.controller});

  final MembershipsController? controller;

  @override
  State<MembershipsScreen> createState() => _MembershipsScreenState();
}

class _MembershipsScreenState extends State<MembershipsScreen> {
  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      controller.load();
    }
  }

  MembershipOffers get _view => widget.controller?.offers ?? _demoOffers(context);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body();
    return AnimatedBuilder(animation: controller, builder: (context, _) => _body());
  }

  Widget _body() {
    final active = _view.active;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 34, 12, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context).membershipsTitle,
                      style: AppTypography.screenTitle.copyWith(fontSize: 26, height: 0.95)),
                ],
              ),
              if (_view.coachName != null) ...[
                const SizedBox(height: 6),
                Text(AppLocalizations.of(context).withCoach(_view.coachName!),
                    style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
              ],
              const SizedBox(height: 20),
              if (active != null) ...[
                _activeCard(active),
                const SizedBox(height: 18),
              ],
              if (_view.pending != null) ...[
                _pendingCard(_view.pending!),
                const SizedBox(height: 18),
              ],
              if (_view.plans.isEmpty)
                _emptyState()
              else ...[
                Text(AppLocalizations.of(context).chooseTier,
                    style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
                const SizedBox(height: 12),
                for (final plan in _view.plans) ...[
                  _planCard(plan, current: active?.planName == plan.name),
                  const SizedBox(height: 12),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _activeCard(ActiveMembership active) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x33E6171F)),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF7A1216), Color(0xFF3A0C0E), Color(0xFF141414)],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppLocalizations.of(context).currentMembership,
              style: AppTypography.label.copyWith(
                  fontSize: 10.5, letterSpacing: 1.2, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          ScriptText(active.planName,
              style: AppTypography.title.copyWith(fontSize: 19, letterSpacing: -0.3)),
          const SizedBox(height: 4),
          _priceLine(
            priceMinor: active.priceMinor,
            period: active.intervalMonths == 1
                ? AppLocalizations.of(context).perMonthLong
                : AppLocalizations.of(context).perMonths(active.intervalMonths),
            light: true,
          ),
          if (active.renewsOn != null) ...[
            const SizedBox(height: 6),
            Text(AppLocalizations.of(context).renewsOn(Formatters.dateShort(active.renewsOn!, arabic: Localizations.localeOf(context).languageCode == 'ar')),
                style: AppTypography.caption.copyWith(fontSize: 11.5)),
          ],
        ],
      ),
    );
  }

  /// Price and period on one line, each its own isolated run: the price keeps
  /// Latin digit order and the period stays a separate word, so nothing can
  /// drag a slash or the period into the middle of the amount.
  Widget _priceLine({required int priceMinor, required String period, bool light = false}) {
    final priceStyle = light
        ? AppTypography.subtitle.copyWith(fontSize: 13.5, color: const Color(0xFFE8D6D6))
        : AppTypography.label.copyWith(fontSize: 14, color: AppColors.red);
    return Row(
      children: [
        ScriptText(Formatters.egp(priceMinor), style: priceStyle),
        const SizedBox(width: 6),
        Text(period,
            style: light
                ? AppTypography.caption.copyWith(fontSize: 12, color: const Color(0xFFE8D6D6))
                : AppTypography.caption.copyWith(fontSize: 12.5, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _planCard(MembershipPlan plan, {required bool current}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: current ? AppColors.red : AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScriptText(plan.name,
              style: AppTypography.title.copyWith(fontSize: 17, letterSpacing: -0.2)),
          const SizedBox(height: 6),
          _priceLine(
            priceMinor: plan.priceMinor,
            period: plan.isMonthly
                ? AppLocalizations.of(context).perMonthShort
                : AppLocalizations.of(context).perMonthsShort(plan.intervalMonths),
          ),
          if (plan.description != null) ...[
            const SizedBox(height: 4),
            Text(plan.description!,
                style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.45)),
          ],
          if (plan.features.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final feature in plan.features)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.check_rounded, size: 14, color: AppColors.green),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(feature,
                          style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: current ? null : () => _choose(plan),
              style: ElevatedButton.styleFrom(
                backgroundColor: current ? AppColors.surfaceRaised : AppColors.red,
                disabledBackgroundColor: AppColors.surfaceRaised,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                current
                    ? AppLocalizations.of(context).yourCurrentTier
                    : AppLocalizations.of(context).choosePlan(plan.name),
                style: AppTypography.label.copyWith(
                    fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(
        _view.hasCoach
            ? AppLocalizations.of(context).noTiersCoach(_view.coachName!)
            : AppLocalizations.of(context).noTiersYet,
        style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5),
      ),
    );
  }

  Future<void> _choose(MembershipPlan plan) async {
    final controller = widget.controller;
    final demo = controller == null || controller.isDemo;
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => MembershipConfirmationScreen(
        plan: plan,
        coachName: _view.coachName,
        demo: demo,
        onUploadReceipt: demo ? null : controller.uploadReceipt,
        onSubmit: demo ? null : (path) => controller.submitReceipt(plan, path),
        onSaved: demo ? null : ServiceLocator.notificationPresenter.ensurePermission,
      ),
    ));
    // Coming back from a real submission: re-read so the pending state shows.
    if (!demo) await controller.load();
  }

  Widget _pendingCard(ActiveMembership pending) {
    final l = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x66FFC53D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.pendingMembership,
              style: AppTypography.label.copyWith(
                  fontSize: 10.5, letterSpacing: 1.2, color: AppColors.gold)),
          const SizedBox(height: 8),
          ScriptText(pending.planName,
              style: AppTypography.title.copyWith(fontSize: 19, letterSpacing: -0.3)),
          const SizedBox(height: 3),
          Text(
            '${Formatters.egp(pending.priceMinor)}'
            '${pending.intervalMonths == 1 ? l.perMonthLong : l.perMonths(pending.intervalMonths)}',
            style: AppTypography.subtitle.copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 6),
          Text(l.pendingBody,
              style: AppTypography.caption.copyWith(fontSize: 11.5)),
          if (pending.receiptPath != null) ...[
            const SizedBox(height: 4),
            Text('${l.receiptAttached} ✓',
                style: AppTypography.caption
                    .copyWith(fontSize: 11.5, color: AppColors.green)),
          ],
        ],
      ),
    );
  }
}

/// What the screen shows with no backend: his three tiers, at his prices.
MembershipOffers _demoOffers(BuildContext context) {
  final l = AppLocalizations.of(context);
  return MembershipOffers(
  coachName: 'أحمد خالد',
  plans: [
    MembershipPlan(
      id: 'demo-basic',
      coachId: 'demo-coach',
      name: 'Basic',
      priceMinor: 49900,
      intervalMonths: 1,
      description: l.planBasicDescription,
      sessionsPerMonth: 0,
      features: [l.planBasicFeatureOne, l.planBasicFeatureTwo],
    ),
    MembershipPlan(
      id: 'demo-pro',
      coachId: 'demo-coach',
      name: 'Pro',
      priceMinor: 129900,
      intervalMonths: 3,
      description: l.planProDescription,
      sessionsPerMonth: 4,
      features: [l.planProFeatureOne, l.planProFeatureTwo, l.planProFeatureThree],
    ),
    MembershipPlan(
      id: 'demo-elite',
      coachId: 'demo-coach',
      name: 'Elite',
      priceMinor: 249900,
      intervalMonths: 3,
      description: l.planEliteDescription,
      sessionsPerMonth: 12,
      features: [l.planEliteFeatureOne, l.planEliteFeatureTwo, l.planEliteFeatureThree],
    ),
  ],
  );
}
